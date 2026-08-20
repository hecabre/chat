const items = $input.all();

let systemPrompt = "";
let userQuery = "";
let contextChunks = [];

items.forEach(item => {
  if (item.json.prompt) systemPrompt = item.json.prompt;
  if (item.json.input) userQuery = item.json.input;
  if (item.json.contenido_chunk) contextChunks.push(item.json.contenido_chunk);
});

const uniqueContext = [...new Set(contextChunks)].join("\n\n---\n\n");

return {
  model: "deepseek-chat",   messages: [
    {
      "role": "system",
      "content": systemPrompt
    },
    {
      "role": "user",
      "content": `CONTEXTO:\n${uniqueContext}\n\nPREGUNTA:\n${userQuery}`
    }
  ],
  temperature: 0.2 };