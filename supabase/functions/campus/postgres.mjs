// All JSON parameters are serialized by the record repository. Keep them as
// text on the wire until Postgres applies the explicit JSONB cast.
export const connectionFor = (sql) => ({
  query: (query, values = []) => sql.unsafe(query, values),
});
export const driverFor = (sql) => ({
  ...connectionFor(sql),
  transaction: (run) => sql.begin('isolation level serializable', (tx) => run(connectionFor(tx))),
});
