import os
import shutil
import uuid
import tempfile
from fastapi import FastAPI, UploadFile, File, HTTPException, BackgroundTasks
from fastapi.responses import FileResponse
from pdf2docx import Converter

app = FastAPI()

# Configuration
UPLOAD_DIR = os.path.join(tempfile.gettempdir(), "pdf_conversions")
MAX_FILE_SIZE = 20 * 1024 * 1024  # 20MB

os.makedirs(UPLOAD_DIR, exist_ok=True)

def cleanup_files(file_paths: list):
    """Deletes files from the server after conversion/download."""
    for path in file_paths:
        try:
            if os.path.exists(path):
                os.remove(path)
                print(f"Cleaned up: {path}")
        except Exception as e:
            print(f"Error cleaning up {path}: {e}")

@app.get("/")
async def root():
    return {"message": "PDF to DOCX API is running"}

@app.post("/v1/convert")
async def convert_pdf_to_docx(
    background_tasks: BackgroundTasks,
    file: UploadFile = File(...)
):
    # 1. Validate File Type
    if not file.filename.lower().endswith(".pdf"):
        raise HTTPException(status_code=400, detail="Only PDF files are allowed.")

    # 2. Setup Temporary Paths
    session_id = str(uuid.uuid4())
    pdf_path = os.path.join(UPLOAD_DIR, f"{session_id}.pdf")
    docx_path = os.path.join(UPLOAD_DIR, f"{session_id}.docx")

    try:
        # 3. Save Uploaded File
        size = 0
        with open(pdf_path, "wb") as buffer:
            while content := await file.read(1024 * 1024):  # Read in 1MB chunks
                size += len(content)
                if size > MAX_FILE_SIZE:
                    cleanup_files([pdf_path])
                    raise HTTPException(status_code=413, detail="File too large.")
                buffer.write(content)

        # 4. Perform High-Quality Conversion
        print(f"Starting professional conversion for: {file.filename}")
        cv = Converter(pdf_path)
        try:
            cv.convert(
                docx_path, 
                start=0, 
                end=None, 
                multi_processing=False, 
                line_margin=0.1,
                word_margin=0.1,
                char_margin=0.05,
                line_overlap_threshold=0.9,
                table_recognition=True,
                graphics_recognition=True,
                is_flow=True
            )
        finally:
            cv.close()
        
        print(f"Professional conversion finished: {docx_path}")

        # 5. Prepare Cleanup Task
        background_tasks.add_task(cleanup_files, [pdf_path, docx_path])

        # 6. Return File Response
        return FileResponse(
            path=docx_path,
            filename=file.filename.replace(".pdf", ".docx"),
            media_type="application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        )

    except Exception as e:
        print(f"Error during conversion: {e}")
        cleanup_files([pdf_path, docx_path])
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    import uvicorn
    # Hugging Face Spaces provides the port via the PORT environment variable, defaults to 7860
    port = int(os.environ.get("PORT", 7860))
    uvicorn.run(app, host="0.0.0.0", port=port)
