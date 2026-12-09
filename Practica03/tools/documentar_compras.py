"""Presenta resultados comprobados de las compras; nunca inventa filas del VPS."""
import html


def esc(value):
    return html.escape('NULL' if value is None else str(value))


def sample_table(name, sample):
    header = ''.join(f'<th scope="col">{esc(c)}</th>' for c in sample['columns'])
    rows = ''.join('<tr>' + ''.join(f'<td>{esc(v)}</td>' for v in row) + '</tr>'
                   for row in sample['rows'])
    return (
        '<div class="record-sample"><label>Buscar en estos resultados '
        '<input type="search" placeholder="Filtrar registros mostrados"></label>'
        '<p role="status"></p>'
        f'<div class="scroll"><table aria-label="Resultados comprobados de {esc(name)}">'
        f'<thead><tr>{header}</tr></thead><tbody>{rows}</tbody></table></div>'
        '<div class="sample-pages"><button type="button" data-step="-1">Anterior</button>'
        '<button type="button" data-step="1">Siguiente</button></div></div>'
    )


def case_details(data):
    cases, menu = [], []
    for case in data['cases']:
        number = case['id']
        state = 'cancelled' if case['status'] == 'Canceled' else 'delivered'
        steps = ''.join(f'<li>{esc(step)}</li>' for step in case['steps'])
        tables = ''.join(f'<button type="button" class="table-chip" data-table="{esc(t)}">{esc(t)}</button>'
                         for t in case['tables'])
        pictures = ''
        for evidence in case['evidence']:
            src = f'evidencias/{evidence["file"]}.png'
            caption = evidence['caption']
            pictures += (
                '<figure class="evidence-card">'
                f'<button type="button" data-image="{esc(src)}" data-caption="{esc(caption)}" '
                f'aria-label="Ampliar captura del caso {number}">'
                f'<img src="{esc(src)}" alt="{esc(caption)}" loading="lazy" width="1850" height="1050">'
                '<span>Ampliar captura ↗</span></button>'
                f'<figcaption>{esc(caption)}</figcaption></figure>'
            )
        cases.append(
            f'<article class="case-detail panel" id="caso-{number}">'
            f'<div class="section-heading"><div><p class="eyebrow">CASO {number}</p>'
            f'<h3>{esc(case["title"])}</h3></div><span class="state {state}">{esc(case["status"])}</span></div>'
            f'<p>{esc(case["summary"])}</p><div class="case-meta">'
            f'<span>Orden <strong>{case["order_id"]}</strong></span>'
            f'<code>{esc(case["code"])}</code><span>Importe inicial <strong>${esc(case["amount"])}</strong></span></div>'
            f'<ol class="case-steps">{steps}</ol><h4>Tablas que intervienen</h4>'
            f'<div class="table-chips">{tables}</div><h4>Comprobación en MySQL</h4>'
            f'<div class="evidence-grid">{pictures}</div></article>'
        )
        menu.append(f'<a href="#caso-{number}" class="case-nav"><span>{number:02}</span>'
                    f'<span>{esc(case["title"])}</span><i class="{state}" aria-label="{esc(case["status"])}"></i></a>')
    return ''.join(cases), ''.join(menu)


def counts_summary(snapshot):
    if not snapshot:
        return '<p>Falta una medición completa de filas del VPS.</p>'
    counts = snapshot['counts']
    fmt = lambda n: f'{n:,}'.replace(',', ' ')
    values = [('Órdenes', 'tb_orders'), ('Carritos', 'tb_carts'), ('Partidas', 'tbd_order_items'),
              ('Pagos', 'tb_payments'), ('Transacciones', 'tb_payment_transaction'),
              ('Envíos', 'tb_shipments'), ('Cancelaciones', 'tb_order_cancellations'),
              ('Devoluciones', 'tb_returns'), ('Reembolsos', 'tb_refunds')]
    cards = ''.join(f'<div class="kpi"><b>{fmt(counts[key])}</b><span>{label}</span></div>'
                    for label, key in values)
    return f'<div class="kpis purchase-counts">{cards}</div>'
