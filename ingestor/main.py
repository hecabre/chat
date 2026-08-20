import os

import psycopg2
from langchain_text_splitters import MarkdownHeaderTextSplitter
from openai import OpenAI

DATA_PATH = "/app/data"

BOT_NUMBER = os.environ["BOT_NUMBER"]

client = OpenAI(api_key=os.environ["OPENAI_API_KEY"])

conn = psycopg2.connect(os.environ["DATABASE_URL"])
cur = conn.cursor()

cur.execute(
    """
    INSERT INTO bots (numero_bot)
    VALUES (%s)
    ON CONFLICT (numero_bot) DO NOTHING;
    """,
    (BOT_NUMBER,),
)


def generate_embedding(text: str):
    response = client.embeddings.create(
        model="text-embedding-3-small", input=text, dimensions=1024
    )

    return response.data[0].embedding


def process_markdown(file_path):
    with open(file_path, "r", encoding="utf-8") as f:
        content = f.read()

    headers_to_split_on = [
        ("#", "Header 1"),
        ("##", "Header 2"),
        ("###", "Header 3"),
    ]

    splitter = MarkdownHeaderTextSplitter(headers_to_split_on=headers_to_split_on)

    chunks = splitter.split_text(content)

    filename = os.path.basename(file_path)

    for chunk in chunks:
        context_prefix = " > ".join([str(v) for v in chunk.metadata.values()])

        full_content = f"{context_prefix}\n{chunk.page_content}"

        print(f"Embedding chunk: {full_content[:80]}...")

        embedding = generate_embedding(full_content)

        query = """
        INSERT INTO pdf_rag (
            numero_bot,
            nombre_archivo,
            contenido_chunk,
            embedding
        )
        VALUES (%s, %s, %s, %s)
        ON CONFLICT (numero_bot, contenido_chunk)
        DO UPDATE SET
            embedding = EXCLUDED.embedding,
            nombre_archivo = EXCLUDED.nombre_archivo;
        """

        cur.execute(
            query,
            (
                BOT_NUMBER,
                filename,
                full_content,
                embedding,
            ),
        )


for file in os.listdir(DATA_PATH):
    if file.endswith(".md"):
        print(f"Procesando: {file}...")
        process_markdown(f"{DATA_PATH}/{file}")

conn.commit()

cur.close()
conn.close()

print("Ingestión con OpenAI completada.")
