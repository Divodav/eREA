// Prépare une photo avant l'envoi : JPEG de 1600 px au plus, comme dans l'app.
// Le passage par un canvas retire aussi les métadonnées (dont la position GPS).

class PhotoError extends Error {
  constructor(message) {
    super(message);
    this.name = 'PhotoError';
  }
}

function loadImage(file) {
  return new Promise((resolve, reject) => {
    const url = URL.createObjectURL(file);
    const image = new Image();
    image.onload = () => { URL.revokeObjectURL(url); resolve(image); };
    image.onerror = () => {
      URL.revokeObjectURL(url);
      reject(new PhotoError('Cette photo ne peut pas être lue. Choisissez une image JPEG ou PNG.'));
    };
    image.src = url;
  });
}

export async function preparePhoto(file, { square = false, max = 1600 } = {}) {
  if (!file || file.size === 0) throw new PhotoError('La photo choisie est vide.');
  const image = await loadImage(file);
  const { naturalWidth: width, naturalHeight: height } = image;
  if (!width || !height) throw new PhotoError('Cette photo ne peut pas être lue. Choisissez-en une autre.');

  const side = Math.min(width, height);
  const source = square
    ? { x: (width - side) / 2, y: (height - side) / 2, w: side, h: side }
    : { x: 0, y: 0, w: width, h: height };
  const ratio = Math.min(1, max / Math.max(source.w, source.h));
  const canvas = document.createElement('canvas');
  canvas.width = Math.max(1, Math.round(source.w * ratio));
  canvas.height = Math.max(1, Math.round(source.h * ratio));
  const context = canvas.getContext('2d');
  context.fillStyle = '#ffffff';
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.drawImage(image, source.x, source.y, source.w, source.h, 0, 0, canvas.width, canvas.height);

  const blob = await new Promise((resolve) => { canvas.toBlob(resolve, 'image/jpeg', 0.82); });
  if (!blob) throw new PhotoError('La photo n’a pas pu être préparée. Réessayez.');
  return blob;
}
