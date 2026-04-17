# Use a lightweight Python base image
FROM python:3.11-slim

# Set environment variables
ENV PYTHONDONTWRITEBYTECODE 1
ENV PYTHONUNBUFFERED 1
ENV HOME=/home/user \
    PATH=/home/user/.local/bin:$PATH

# Install system dependencies needed for PDF conversion and OCR
RUN apt-get update && apt-get install -y \
    libgl1 \
    libglib2.0-0 \
    tesseract-ocr \
    libtesseract-dev \
    poppler-utils \
    && rm -rf /var/lib/apt/lists/*

# Set up a new user named "user" with UID 1000
RUN useradd -m -u 1000 user
USER user
WORKDIR $HOME/app

# Copy requirements and install dependencies
# We use --user to ensure permissions are correct in the home directory
COPY --chown=user requirements.txt .
RUN pip install --no-cache-dir --user -r requirements.txt

# Copy the application code
COPY --chown=user . .

# Hugging Face Spaces expects the app to listen on port 7860
EXPOSE 7860

# Command to run the application
CMD ["python", "main.py"]
