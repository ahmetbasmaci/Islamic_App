"""Official Google Play Developer API v3 publisher for Zad Al-Mumin.

Reads configuration from environment variables or .env (never hardcoded):
  PLAY_PACKAGE_NAME          (e.g. com.ahmet.zad_almumin)
  PLAY_SERVICE_ACCOUNT_JSON  (path to Service Account JSON key)

Usage examples:
  python scripts/play_store/publish_play_store.py --verify
  python scripts/play_store/publish_play_store.py --upload-listings docs/play_store/metadata --commit
  python scripts/play_store/publish_play_store.py --upload-aab build/app/outputs/bundle/release/app-release.aab --track production --status completed --release-notes-dir docs/play_store/release_notes --commit
"""
import argparse
import glob
import json
import os
import sys
import time
from typing import Dict, List

from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.http import MediaFileUpload

SCOPES = ['https://www.googleapis.com/auth/androidpublisher']


def exec_retry(request_factory, attempts: int = 4):
    last_err = None
    for i in range(attempts):
        try:
            return request_factory().execute(num_retries=3)
        except (ConnectionResetError, TimeoutError, OSError) as err:
            last_err = err
            if i + 1 < attempts:
                time.sleep(2 * (i + 1))
    raise last_err


def load_dotenv(path: str = '.env') -> None:
    if not os.path.exists(path):
        return
    with open(path, 'r', encoding='utf-8') as fh:
        for raw in fh:
            line = raw.strip()
            if not line or line.startswith('#') or '=' not in line:
                continue
            k, v = line.split('=', 1)
            os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))


def get_service(key_path: str):
    creds = service_account.Credentials.from_service_account_file(key_path, scopes=SCOPES)
    return build('androidpublisher', 'v3', credentials=creds, cache_discovery=False)


def verify_access(service, package_name: str) -> None:
    edit = service.edits().insert(body={}, packageName=package_name).execute()
    edit_id = edit['id']
    try:
        tracks = service.edits().tracks().list(packageName=package_name, editId=edit_id).execute()
        listings = service.edits().listings().list(packageName=package_name, editId=edit_id).execute()
        print(f'VERIFIED_PACKAGE={package_name}')
        print('TRACKS:')
        for t in tracks.get('tracks', []):
            rels = t.get('releases', [])
            summary = [(r.get('name'), r.get('status'), r.get('versionCodes')) for r in rels]
            print(f"  - {t.get('track')}: {summary}")
        print('LISTINGS:')
        for l in listings.get('listings', []):
            print(f"  - {l.get('language')}: {l.get('title')}")
    finally:
        service.edits().delete(packageName=package_name, editId=edit_id).execute()


def upload_listings(
    service,
    package_name: str,
    edit_id: str,
    metadata_dir: str,
    text_only: bool = False,
) -> None:
    listings_json = os.path.join(metadata_dir, 'listings.json')
    if os.path.exists(listings_json):
        with open(listings_json, 'r', encoding='utf-8') as fh:
            data: Dict[str, Dict[str, str]] = json.load(fh)
        for lang, fields in data.items():
            body = {
                'language': lang,
                'title': fields['title'],
                'shortDescription': fields['shortDescription'],
                'fullDescription': fields['fullDescription'],
            }
            if fields.get('video'):
                body['video'] = fields['video']
            service.edits().listings().update(
                packageName=package_name,
                editId=edit_id,
                language=lang,
                body=body,
            ).execute()
            print(f'Updated listing text for {lang}')
            if text_only:
                continue

            # Optional per-locale icon, featureGraphic, phoneScreenshots
            lang_dir = os.path.join(metadata_dir, lang)
            icon_path = os.path.join(lang_dir, 'icon.png')
            if not os.path.exists(icon_path):
                icon_path = os.path.join(metadata_dir, 'icon.png')
            if os.path.exists(icon_path):
                exec_retry(
                    lambda p=icon_path, l=lang: service.edits().images().upload(
                        packageName=package_name,
                        editId=edit_id,
                        language=l,
                        imageType='icon',
                        media_body=MediaFileUpload(p, mimetype='image/png', resumable=False),
                    )
                )
                print(f'Uploaded icon for {lang}')

            fg_path = os.path.join(lang_dir, 'featureGraphic.png')
            if not os.path.exists(fg_path):
                fg_path = os.path.join(metadata_dir, 'featureGraphic.png')
            if os.path.exists(fg_path):
                exec_retry(
                    lambda p=fg_path, l=lang: service.edits().images().upload(
                        packageName=package_name,
                        editId=edit_id,
                        language=l,
                        imageType='featureGraphic',
                        media_body=MediaFileUpload(p, mimetype='image/png', resumable=False),
                    )
                )
                print(f'Uploaded featureGraphic for {lang}')

            shots = sorted(glob.glob(os.path.join(lang_dir, 'phoneScreenshots', '*.png')))
            if shots:
                exec_retry(
                    lambda l=lang: service.edits().images().deleteall(
                        packageName=package_name,
                        editId=edit_id,
                        language=l,
                        imageType='phoneScreenshots',
                    )
                )
                for sp in shots[:8]:
                    exec_retry(
                        lambda p=sp, l=lang: service.edits().images().upload(
                            packageName=package_name,
                            editId=edit_id,
                            language=l,
                            imageType='phoneScreenshots',
                            media_body=MediaFileUpload(p, mimetype='image/png', resumable=False),
                        )
                    )
                print(f'Uploaded {min(len(shots), 8)} phoneScreenshots for {lang}')


def assign_track(
    service,
    package_name: str,
    edit_id: str,
    version_code: int,
    track: str,
    status: str,
    release_name: str,
    notes_dir: str,
) -> int:
    release_notes: List[Dict[str, str]] = []
    if notes_dir and os.path.isdir(notes_dir):
        notes_file = os.path.join(notes_dir, 'release_notes.json')
        if os.path.exists(notes_file):
            with open(notes_file, 'r', encoding='utf-8') as fh:
                notes_map = json.load(fh)
            for lang, text in notes_map.items():
                release_notes.append({'language': lang, 'text': text})

    release_body = {
        'name': release_name or f'v{version_code}',
        'versionCodes': [str(version_code)],
        'status': status,
    }
    if release_notes:
        release_body['releaseNotes'] = release_notes

    service.edits().tracks().update(
        packageName=package_name,
        editId=edit_id,
        track=track,
        body={'track': track, 'releases': [release_body]},
    ).execute()
    print(f'Assigned versionCode={version_code} to track={track} (status={status})')
    return version_code


def upload_aab(
    service,
    package_name: str,
    edit_id: str,
    aab_path: str,
    track: str,
    status: str,
    release_name: str,
    notes_dir: str,
) -> int:
    media = MediaFileUpload(aab_path, mimetype='application/octet-stream', resumable=True)
    bundle = service.edits().bundles().upload(
        packageName=package_name,
        editId=edit_id,
        media_body=media,
    ).execute()
    version_code = bundle['versionCode']
    print(f'Uploaded AAB versionCode={version_code}')
    return assign_track(
        service, package_name, edit_id, version_code, track, status, release_name, notes_dir
    )


def main() -> None:
    load_dotenv()
    parser = argparse.ArgumentParser(description='Publish Zad Al-Mumin to Google Play Store')
    parser.add_argument('--package', default=os.environ.get('PLAY_PACKAGE_NAME', ''))
    parser.add_argument('--service-account', default=os.environ.get('PLAY_SERVICE_ACCOUNT_JSON', ''))
    parser.add_argument('--verify', action='store_true')
    parser.add_argument('--upload-listings', default='')
    parser.add_argument('--text-only', action='store_true', help='Update listing text only without re-uploading icons/screenshots')
    parser.add_argument('--upload-aab', default='')
    parser.add_argument('--promote-version-code', type=int, default=0)
    parser.add_argument('--track', default='internal', choices=['internal', 'alpha', 'beta', 'production'])
    parser.add_argument('--status', default='draft', choices=['draft', 'completed', 'inProgress', 'halted'])
    parser.add_argument('--release-name', default='')
    parser.add_argument('--release-notes-dir', default='')
    parser.add_argument('--commit', action='store_true', help='Commit the Play Store edit (without this flag, validates & discards)')
    parser.add_argument('--changes-not-sent-for-review', action='store_true', help='Commit changes to Play Console without immediately sending for review')
    args = parser.parse_args()

    if not args.package or not args.service_account:
        sys.exit('ERROR: PLAY_PACKAGE_NAME and PLAY_SERVICE_ACCOUNT_JSON must be set via .env or flags.')
    if not os.path.exists(args.service_account):
        sys.exit(f'ERROR: Service account JSON not found at {args.service_account}')

    service = get_service(args.service_account)

    if args.verify:
        verify_access(service, args.package)
        return

    edit = service.edits().insert(body={}, packageName=args.package).execute()
    edit_id = edit['id']
    try:
        if args.upload_listings:
            upload_listings(service, args.package, edit_id, args.upload_listings, text_only=args.text_only)
        if args.upload_aab:
            upload_aab(
                service,
                args.package,
                edit_id,
                args.upload_aab,
                args.track,
                args.status,
                args.release_name,
                args.release_notes_dir,
            )
        elif args.promote_version_code > 0:
            assign_track(
                service,
                args.package,
                edit_id,
                args.promote_version_code,
                args.track,
                args.status,
                args.release_name,
                args.release_notes_dir,
            )
        if args.commit:
            commit_kwargs = {'packageName': args.package, 'editId': edit_id}
            if args.changes_not_sent_for_review:
                commit_kwargs['changesNotSentForReview'] = True
            service.edits().commit(**commit_kwargs).execute()
            print('COMMITTED_SUCCESSFULLY')
        else:
            service.edits().validate(packageName=args.package, editId=edit_id).execute()
            service.edits().delete(packageName=args.package, editId=edit_id).execute()
            print('VALIDATED_DRY_RUN_ONLY')
    except Exception:
        try:
            service.edits().delete(packageName=args.package, editId=edit_id).execute()
        except Exception:
            pass
        raise


if __name__ == '__main__':
    main()
