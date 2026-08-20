/** 
    QUERY DE RAG:
    La siguiente query hace un select de todas las columnas, y después usa la <==> que es la distancia coseno
    Si el resultado es completamente exacto la distancia es 0, si son opuestos es 2.
    Como queremos ver que tan parecidos son, tenemos que restar 1.
    Porque 1 - 0 = 0 Eso significa que son exactos, la concidencia es 100%
    Si el resultado es 1 sería 1 - 1 = 0 no tiene nada de coincidencia.
    Como el resultado mas exacto está mas cerca del 0 se ordena descendentemente.
**/
SELECT *, 
        (1 - (embedding <=> '{{ $json.vector_input }}')) AS similarity
FROM pdf_rag
WHERE numero_bot = {{ $json.numero_bot }}
ORDER BY similarity DESC
LIMIT 5;


SELECT contenido_chunk, 
       (1 - (embedding <=> '[{{ $json.vector_input }}]')) AS similarity
FROM pdf_rag
WHERE numero_bot = {{ $json.numero_bot }}
ORDER BY similarity DESC
LIMIT 5;
