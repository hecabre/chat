const items = $input.all();

const inputObj = items.find((item) => item.json.input);

const responseObj = items.find(
  (item) =>
    item.json.choices && item.json.choices[0] && item.json.choices[0].message,
);

const pregunta = inputObj ? inputObj.json.input : "Pregunta no encontrada";
const respuesta = responseObj
  ? responseObj.json.choices[0].message.content
  : "Respuesta no encontrada";

return {
  pregunta: pregunta,
  respuesta: respuesta,
  redisValue: JSON.stringify({ p: pregunta, r: respuesta }),
};
