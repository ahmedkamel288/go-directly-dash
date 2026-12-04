@echo off
echo ========================================================
echo Setting CORS for Firebase Storage Bucket:
echo gs://go-directly-64e21.firebasestorage.app
echo ========================================================
echo.
echo Running gsutil...
gsutil cors set cors.json gs://go-directly-64e21.firebasestorage.app
if %errorlevel% neq 0 (
    echo.
    echo gsutil failed or not in PATH, trying gcloud storage...
    gcloud storage buckets update gs://go-directly-64e21.firebasestorage.app --cors-file=cors.json
)
echo.
echo If both CLI tools are not installed locally, you can open
echo Google Cloud Shell at https://console.cloud.google.com/
echo and run:
echo   echo '[{"origin":["*"],"method":["GET","HEAD"],"maxAgeSeconds":3600}]' > cors.json
echo   gsutil cors set cors.json gs://go-directly-64e21.firebasestorage.app
echo.
pause
