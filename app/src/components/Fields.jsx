import { useId } from "react";

export function Field({ nhan, goiY, children, ...p }) {
  const id = useId();
  return (
    <div className="o">
      <label htmlFor={id}>{nhan}</label>
      {children ? children(id) : <input id={id} aria-describedby={goiY ? id + "g" : undefined} {...p} />}
      {goiY && <small id={id + "g"}>{goiY}</small>}
    </div>
  );
}
export const SelectField = ({ nhan, ds, ...p }) => (
  <Field nhan={nhan}>
    {(id) => (
      <select id={id} {...p}>
        {ds.map(([v, t]) => (
          <option key={v} value={v}>
            {t}
          </option>
        ))}
      </select>
    )}
  </Field>
);
