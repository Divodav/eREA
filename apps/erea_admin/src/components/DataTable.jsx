import React, { useState } from 'react';
import { cell } from './Layout.jsx';

export function DataTable({ rows = [], columns, onRow }) {
  const [sort, setSort] = useState(null);
  const [ascending, setAscending] = useState(true);

  const displayed = sort
    ? [...rows].sort(
        (a, b) =>
          String(a[sort] ?? '').localeCompare(String(b[sort] ?? ''), 'fr', {
            numeric: true,
          }) * (ascending ? 1 : -1)
      )
    : rows;

  return (
    <div className="table-wrap">
      <table>
        <thead>
          <tr>
            {columns.map((c) => (
              <th key={c.key}>
                <button
                  className="table-sort"
                  onClick={() => {
                    if (sort === c.key) setAscending((v) => !v);
                    else {
                      setSort(c.key);
                      setAscending(true);
                    }
                  }}
                >
                  {c.label}
                  {sort === c.key ? (ascending ? ' ↑' : ' ↓') : ''}
                </button>
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {displayed.map((r, i) => (
            <tr key={r.id ?? r.user_id ?? i}>
              {columns.map((c, j) => (
                <td key={c.key}>
                  {onRow && j === 0 ? (
                    <button className="row-link" onClick={() => onRow(r)}>
                      {cell(r[c.key], c, r)}
                    </button>
                  ) : (
                    cell(r[c.key], c, r)
                  )}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
