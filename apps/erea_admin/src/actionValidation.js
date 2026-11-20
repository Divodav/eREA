export function validateActionDialog(fields, data, reasonRequired, reason) {
  const errors = {};

  for (const field of fields) {
    if (field.required === false) continue;
    const value = data[field.key];
    if (field.options) {
      const allowed = field.options.map((option) => option.value ?? option);
      if (!allowed.some((option) => String(option) === String(value ?? ''))) {
        errors[field.key] = 'Sélectionnez une valeur.';
      }
      continue;
    }

    if (field.type === 'number') {
      if (value === '' || value === null || value === undefined || !Number.isFinite(Number(value))) {
        errors[field.key] = 'Saisissez une valeur numérique.';
        continue;
      }
      const numeric = Number(value);
      if (field.min !== undefined && numeric < field.min) errors[field.key] = `Minimum ${field.min}.`;
      if (field.max !== undefined && numeric > field.max) errors[field.key] = `Maximum ${field.max}.`;
      if (!errors[field.key] && field.validate) {
        const message = field.validate(numeric, data);
        if (message) errors[field.key] = message;
      }
      continue;
    }

    if (String(value ?? '').trim().length === 0) errors[field.key] = 'Ce champ est obligatoire.';
    else if (field.validate) {
      const message = field.validate(value, data);
      if (message) errors[field.key] = message;
    }
  }

  if (reasonRequired && String(reason ?? '').trim().length < 3) {
    errors.reason = 'La justification doit contenir au moins 3 caractères.';
  }
  return errors;
}
