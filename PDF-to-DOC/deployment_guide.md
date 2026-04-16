# Google Cloud Run Deployment Guide (Ephemeral & Privacy-First)

This guide explains how to deploy your PDF-to-DOC conversion backend to Google Cloud Run. Cloud Run uses an **ephemeral file system** (in-memory `/tmp` storage), which means all data is permanently erased as soon as the container instance shuts down. Our code also includes an explicit cleanup task to delete files immediately after the user downloads them.

---

## 1. Prerequisites
*   [Google Cloud SDK (gcloud CLI)](https://cloud.google.com/sdk/docs/install) installed and initialized.
*   Docker installed on your local machine (optional but recommended for testing).
*   A Google Cloud Project with Billing enabled.

---

## 2. Prepare the Backend
Your current `backend/main.py` is already optimized for Cloud Run because it:
1.  Uses `/tmp` for processing (Cloud Run's in-memory storage).
2.  Uses `BackgroundTasks` to delete files immediately after the response is sent.
3.  Reads the `PORT` environment variable dynamically.

---

## 3. Deployment Steps

### Step 1: Login to Google Cloud
Open your terminal and run:
```powershell
gcloud auth login
gcloud auth configure-docker
```

### Step 2: Set your Project ID
Replace `YOUR_PROJECT_ID` with your actual Google Cloud Project ID:
```powershell
gcloud config set project YOUR_PROJECT_ID
```

### Step 3: Enable Required APIs
```powershell
gcloud services enable run.googleapis.com containerregistry.googleapis.com
```

### Step 4: Build and Push the Image
From the **root folder** of your project (where the `backend/` folder is), run:
```powershell
gcloud builds submit --tag gcr.io/YOUR_PROJECT_ID/pdf-converter backend/
```

### Step 5: Deploy to Cloud Run
Run the following command to deploy. We will set the memory to **2Gi** and CPU to **2** to ensure high-performance PDF conversion:

```powershell
gcloud run deploy pdf-converter `
  --image gcr.io/YOUR_PROJECT_ID/pdf-converter `
  --platform managed `
  --region us-central1 `
  --allow-unauthenticated `
  --memory 2Gi `
  --cpu 2 `
  --timeout 300 `
  --max-instances 10
```

---

## 4. Privacy & Data Handling (Technical Details)

*   **No Persistent Storage:** We do **not** mount any Cloud Storage buckets or databases.
*   **Ephemeral Memory:** The `UPLOAD_DIR = "/tmp/pdf_conversions"` in `main.py` writes to the container's RAM. When the request finishes or the container scales down, this data vanishes.
*   **Explicit Cleanup:** The `cleanup_files` function in `main.py` is triggered by FastAPI's `BackgroundTasks` immediately after the file is streamed to the user, ensuring the `/tmp` folder stays empty.
*   **Encryption:** All data in transit to/from Cloud Run is encrypted via HTTPS (TLS).

---

## 5. Update your Flutter App
Once deployed, Google will provide a URL (e.g., `https://pdf-converter-xyz.a.run.app`). 

1.  Open `lib/src/core/constants.dart`.
2.  Change `baseUrl` to your new Cloud Run URL.
3.  Rebuild your APK.

---

## 6. Cleanup (Optional)
If you want to delete the deployment later to avoid any potential costs:
```powershell
gcloud run services delete pdf-converter --region us-central1
```
