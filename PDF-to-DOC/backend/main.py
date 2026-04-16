import os
import shutil
import uuid
from fastapi import FastAPI, UploadFile, File, HTTPException, BackgroundTasks
from fastapi.responses import FileResponse
from pdf2docx import Converter

app = FastAPI()

# Configuration
UPLOAD_DIR = "/tmp/pdf_conversions"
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
        # 3. Save Uploaded File (Privacy: In-memory streaming to disk)
        size = 0
        with open(pdf_path, "wb") as buffer:
            while content := await file.read(1024 * 1024):  # Read in 1MB chunks
                size += len(content)
                if size > MAX_FILE_SIZE:
                    cleanup_files([pdf_path])
                    raise HTTPException(status_code=413, detail="File too large.")
                buffer.write(content)

        # 4. Perform High-Quality Conversion
        # These settings are tuned to match professional standards (like iLovePDF):
        # - is_flow=True: Creates a clean, editable Word doc without excessive text boxes.
        # - graphics_recognition=True: Ensures underlines, borders, and lines are preserved.
        # - table_recognition=True: Rebuilds real Word tables for better formatting.
        print(f"Starting professional conversion for: {file.filename}")
        cv = Converter(pdf_path)
        cv.convert(
            docx_path, 
            start=0, 
            end=None, 
            multi_processing=False, 
            line_margin=0.1,           # Precise line grouping
            word_margin=0.1,           # Precise word grouping
            char_margin=0.05,          # Precise character grouping
            line_overlap_threshold=0.9,# High precision for overlaps (fixes underlines)
            table_recognition=True,    # Robust table handling
            graphics_recognition=True, # Catch all lines/shapes/underlines
            is_flow=True               # Standard for editable, high-quality documents
        )
        cv.close()
        print(f"Professional conversion finished: {docx_path}")
        print(f"Conversion finished: {docx_path}")

        # 5. Prepare Cleanup Task (Privacy: Delete after response)
        background_tasks.add_task(cleanup_files, [pdf_path, docx_path])

        # 6. Return File Response
        return FileResponse(
            path=docx_path,
            filename=file.filename.replace(".pdf", ".docx"),
            media_type="application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        )

    except Exception as e:
        cleanup_files([pdf_path, docx_path])
        raise HTTPException(status_code=500, detail=str(e))

if __name__ == "__main__":
    import uvicorn
    # Cloud Run provides the port via the PORT environment variable
    port = int(os.environ.get("PORT", 8000))
    uvicorn.run(app, host="0.0.0.0", port=port)
