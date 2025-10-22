FROM python:3.8

WORKDIR /app

# Install vulnerable packages with known CVEs
RUN pip install flask==1.1.1 \
    Jinja2==2.11.0 \
    PyYAML==5.3 \
    requests==2.20.0 \
    urllib3==1.24.1 \
    cryptography==2.8

COPY . .

EXPOSE 3000

CMD ["python", "app.py"]
