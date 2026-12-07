/* ============================================================
   Boleta de Vulnerabilidad Económica — Guayaquil 2023
   Consume /api/data.php para los gráficos y /api/simulate.php
   para el simulador basado en los modelos MCO + LOGIT.
   ============================================================ */

const API = 'api';

// Paleta compartida con el CSS
const COLORS = {
  ink: '#16233F',
  ochre: '#C8942F',
  ochreSoft: '#E8C97C',
  brick: '#A8402F',
  brickSoft: '#E7C3BA',
  teal: '#2E6B54',
  tealSoft: '#C7DDD2',
  mute: '#5B564A',
};

Highcharts.setOptions({
  chart: {
    style: { fontFamily: 'IBM Plex Sans, sans-serif' },
    backgroundColor: 'transparent',
  },
  title: { text: null },
  credits: { enabled: false },
  colors: [COLORS.ink, COLORS.ochre, COLORS.brick, COLORS.teal, COLORS.ochreSoft],
});

async function fetchJSON(url, opts) {
  const res = await fetch(url, opts);
  if (!res.ok) throw new Error('Error de red: ' + res.status);
  return res.json();
}

/* ---------------- HERO STATS ---------------- */
async function cargarResumen() {
  try {
    const d = await fetchJSON(`${API}/data.php?tipo=resumen`);
    document.getElementById('st-total').textContent  = d.total_hogares.toLocaleString('es-EC');
    document.getElementById('st-nocbf').textContent   = d.pct_no_cbf + '%';
    document.getElementById('st-pobres').textContent  = d.pct_pobres + '%';
    document.getElementById('st-ingpc').textContent   = '$' + d.ingpc_promedio.toLocaleString('es-EC');
  } catch (e) {
    console.warn('No se pudo cargar el resumen (¿MySQL/API activos?)', e);
  }
}

/* ---------------- 1. CONDICIÓN LABORAL ---------------- */
async function chartCondact() {
  const data = await fetchJSON(`${API}/data.php?tipo=condact`);
  Highcharts.chart('chart-condact', {
    chart: { type: 'bar' },
    xAxis: { categories: data.map(d => d.condicion_laboral), title: { text: null } },
    yAxis: { title: { text: 'Porcentaje (%)' } },
    tooltip: { valueSuffix: '%' },
    legend: { enabled: false },
    series: [{
      name: '% de hogares',
      data: data.map(d => d.porcentaje),
      color: COLORS.ink,
      dataLabels: { enabled: true, format: '{y}%' },
    }],
  });
}

/* ---------------- 2. BRECHA DE INGRESO ---------------- */
async function chartBrecha() {
  const data = (await fetchJSON(`${API}/data.php?tipo=brecha`))
    .filter(d => d.condicion_laboral !== 'Empleo adecuado/pleno');
  Highcharts.chart('chart-brecha', {
    chart: { type: 'bar' },
    xAxis: { categories: data.map(d => d.condicion_laboral) },
    yAxis: { title: { text: 'Brecha (%)' }, max: 70 },
    tooltip: { valueSuffix: '%' },
    legend: { enabled: false },
    series: [{
      name: 'Brecha vs. empleo adecuado',
      data: data.map(d => d.brecha_pct),
      color: COLORS.brick,
      dataLabels: { enabled: true, format: '{y}%' },
    }],
  });
}

/* ---------------- 3. COBERTURA CBF ---------------- */
async function chartCBF() {
  const data = await fetchJSON(`${API}/data.php?tipo=cbf`);
  Highcharts.chart('chart-cbf', {
    chart: { type: 'bar' },
    xAxis: { categories: data.map(d => d.condicion_laboral) },
    yAxis: { min: 0, max: 100, title: { text: '% de hogares' } },
    tooltip: { valueSuffix: '%' },
    plotOptions: { series: { stacking: 'normal' } },
    series: [
      { name: 'No cubre CBF', data: data.map(d => d.pct_no_cubre), color: COLORS.brick },
      { name: 'Sí cubre CBF', data: data.map(d => d.pct_si_cubre), color: COLORS.teal },
    ],
  });
}

/* ---------------- 4. POBREZA POR SEXO ---------------- */
async function chartPobrezaSexo() {
  const data = await fetchJSON(`${API}/data.php?tipo=pobreza_sexo`);
  const categorias = [...new Set(data.map(d => d.condicion_laboral))];
  const hombres = categorias.map(c => data.find(d => d.condicion_laboral === c && d.sexo === 'Hombre')?.pct_pobre ?? 0);
  const mujeres = categorias.map(c => data.find(d => d.condicion_laboral === c && d.sexo === 'Mujer')?.pct_pobre ?? 0);

  Highcharts.chart('chart-pobreza', {
    chart: { type: 'bar' },
    xAxis: { categories: categorias },
    yAxis: { title: { text: '% en pobreza' } },
    tooltip: { valueSuffix: '%' },
    series: [
      { name: 'Hombre', data: hombres, color: COLORS.ink },
      { name: 'Mujer', data: mujeres, color: COLORS.brick },
    ],
  });
}

/* ---------------- 5. ACCESO A IESS ---------------- */
async function chartIESS() {
  const data = await fetchJSON(`${API}/data.php?tipo=iess`);
  Highcharts.chart('chart-iess', {
    chart: { type: 'bar' },
    xAxis: { categories: data.map(d => d.condicion_laboral) },
    yAxis: { title: { text: '% con IESS' }, max: 100 },
    tooltip: { valueSuffix: '%' },
    legend: { enabled: false },
    series: [{
      name: '% con IESS',
      data: data.map(d => d.pct_iess),
      color: COLORS.teal,
      dataLabels: { enabled: true, format: '{y}%' },
    }],
  });
}

/* ---------------- SIMULADOR ---------------- */
function pintarReceipt(r) {
  const box = document.getElementById('receipt');
  const colorBadge = r.cubre_canasta ? 'ok' : 'bad';
  const textoBadge = r.cubre_canasta
    ? 'SU INGRESO CUBRE LA CANASTA'
    : 'SU INGRESO NO CUBRE LA CANASTA';

  const barColor = r.nivel_riesgo === 'alto' ? COLORS.brick
                  : r.nivel_riesgo === 'medio' ? COLORS.ochre
                  : COLORS.teal;

  const riesgoTexto = {
    alto: 'Riesgo de pobreza ALTO',
    medio: 'Riesgo de pobreza MEDIO',
    bajo: 'Riesgo de pobreza BAJO',
  }[r.nivel_riesgo];

  const compGrupo = r.grupo_comparacion.ingreso_promedio_real !== null
    ? `<div class="receipt-line"><span>Promedio real del grupo</span><span class="val">$${r.grupo_comparacion.ingreso_promedio_real.toLocaleString('es-EC')}</span></div>
       <div class="receipt-line"><span>Hogares en ese grupo</span><span class="val">${r.grupo_comparacion.n_hogares_grupo.toLocaleString('es-EC')}</span></div>`
    : '';

  box.innerHTML = `
    <div class="receipt-title">Boleta Económica</div>
    <div class="receipt-sub">Modelo MCO + LOGIT · Guayaquil 2023</div>
    <hr>
    <div class="receipt-line"><span>Ingreso per cápita estimado</span><span class="val">$${r.ingpc_estimado.toLocaleString('es-EC')}</span></div>
    <div class="receipt-line"><span>Canasta básica per cápita</span><span class="val">$${r.cbf_referencia.toLocaleString('es-EC')}</span></div>
    <div class="receipt-line"><span>Cobertura de la canasta</span><span class="val">${r.porcentaje_cbf}%</span></div>
    <div class="receipt-bar-track">
      <div class="receipt-bar-fill" style="width:${Math.min(r.porcentaje_cbf,100)}%; background:${r.cubre_canasta ? COLORS.teal : COLORS.brick};"></div>
    </div>
    <div class="receipt-badge ${colorBadge}">${textoBadge}</div>
    <hr>
    ${compGrupo}
    <div class="receipt-line"><span>Hacinamiento (pers./cuarto)</span><span class="val">${r.hacinamiento}</span></div>
    <hr>
    <div class="receipt-line"><span>Probabilidad de pobreza</span><span class="val">${r.probabilidad_pobreza}%</span></div>
    <div class="receipt-bar-track">
      <div class="receipt-bar-fill" style="width:${r.probabilidad_pobreza}%; background:${barColor};"></div>
    </div>
    <div class="receipt-risk">${riesgoTexto}</div>
  `;
}

async function onSubmitSim(ev) {
  ev.preventDefault();
  const btn = ev.target.querySelector('button');
  btn.disabled = true;
  btn.textContent = 'Calculando…';

  const payload = {
    condicion_laboral: document.getElementById('condicion_laboral').value,
    sexo: document.getElementById('sexo').value,
    edad: document.getElementById('edad').value,
    nivel_instruccion: document.getElementById('nivel_instruccion').value,
    n_personas: document.getElementById('n_personas').value,
    n_cuartos: document.getElementById('n_cuartos').value,
    tiene_iess: document.getElementById('tiene_iess').checked,
    vivienda_adecuada: document.getElementById('vivienda_adecuada').checked,
  };

  try {
    const r = await fetchJSON(`${API}/simulate.php`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload),
    });
    pintarReceipt(r);
  } catch (e) {
    document.getElementById('receipt').innerHTML =
      `<div class="receipt-empty">No se pudo calcular.<br>Verifique que XAMPP y MySQL estén activos.</div>`;
    console.error(e);
  } finally {
    btn.disabled = false;
    btn.textContent = 'Calcular mi boleta';
  }
}

/* ---------------- INIT ---------------- */
document.addEventListener('DOMContentLoaded', () => {
  cargarResumen();
  chartCondact();
  chartBrecha();
  chartCBF();
  chartPobrezaSexo();
  chartIESS();
  document.getElementById('form-sim').addEventListener('submit', onSubmitSim);
});
