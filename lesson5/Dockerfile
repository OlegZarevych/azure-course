# Use a lightweight Python base image
FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Copy dependency file and install
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy app source
COPY app.py .

# Expose port 5000
EXPOSE 5000

# Define environment variable
ENV APP_ENV=production

# Run the app
CMD ["python", "app.py"]
