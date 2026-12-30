import { useCallback, useState } from "react";
import { useToast } from "../context/ToastContext.jsx";

export function useAction() {
  const notify = useToast();
  const [pending, setPending] = useState(false);
  const run = useCallback(
    async (action, data, onSuccess) => {
      setPending(true);
      try {
        const result = await action(data);
        if (onSuccess) notify(typeof onSuccess === "function" ? onSuccess(result) : onSuccess);
        return result;
      } catch (error) {
        notify(error.message, true);
        return null;
      } finally {
        setPending(false);
      }
    },
    [notify],
  );
  return [run, pending];
}
