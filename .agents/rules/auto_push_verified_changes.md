---
trigger: always_on
---

# Auto Commit & Push After Verified Tasks (Islamic_App)

- **Project-Specific Standing Authorization:** In this repository (`Islamic_App`), the user has explicitly authorized automatic `git commit` and `git push` after completing bug fixes or requested tasks — overriding the global no-auto-push restriction for this workspace only.
- **Verification Gate (Mandatory):** Never push unverified or broken code. Before committing and pushing, always verify that the changes build/analyze/test cleanly (e.g., `flutter analyze`, relevant `flutter test`, and Android Gradle compilation when native Android code/resources are touched).
- **Clean Commits:** Stage only the files relevant to the completed tasks with a clear, descriptive commit message, then push to the active remote branch (`origin main` or current tracked branch).
