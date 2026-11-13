import React from 'react';
import ReactDOM from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import App from './App';
import './index.css';

/* Les animations de révélation ne s'appliquent que si le JS est actif :
   le contenu reste lisible sans JavaScript, à l'impression et pour les robots. */
document.documentElement.classList.add('js-reveal');

ReactDOM.createRoot(document.getElementById('root')).render(
  <React.StrictMode>
    <BrowserRouter>
      <App />
    </BrowserRouter>
  </React.StrictMode>
);
