@echo off
cd /d "%~dp0"
echo === Uploading 3D game to https://github.com/pdntharusha/3d-game ===
git config user.name >nul 2>&1 || git config user.name "pdntharusha"
git config user.email >nul 2>&1 || git config user.email "pdntharusha@users.noreply.github.com"
git config http.postBuffer 524288000
git add -A -- . ":(exclude)upload-to-github.bat"
git commit -m "Upload 3D game project"
git remote remove mine >nul 2>&1
git remote add mine https://github.com/pdntharusha/3d-game.git
echo.
echo === Pushing (about 400 MB, this can take a while). Sign in to GitHub if a window asks. ===
git push -u mine HEAD:main
echo.
if %errorlevel%==0 (echo DONE - check https://github.com/pdntharusha/3d-game) else (echo UPLOAD FAILED - send Claude a screenshot of this window)
pause
