INSERT INTO companies (id, name, tax_id, billing_address)
VALUES (
  '10000000-0000-4000-8000-000000000001',
  'Constructora Peninsular Demo',
  'CPD010101AA1',
  'Mérida, Yucatán, México'
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO customers (id, company_id, name, email, phone, tax_id)
VALUES (
  '20000000-0000-4000-8000-000000000001',
  '10000000-0000-4000-8000-000000000001',
  'Cliente de demostración',
  'cliente.demo@rentek.local',
  '+52 999 000 0000',
  'CPD010101AA1'
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO machines
  (id, code, brand, model, name, category, description, status, specifications, depot_lat, depot_lng)
VALUES
  ('30000000-0000-4000-8000-000000000001', 'EXC-320', 'Caterpillar', '320 GC',
   'Excavadora hidráulica 320 GC', 'Excavadora',
   'Excavadora sobre orugas para excavación general y movimiento de tierra.',
   'available', '{"operatingWeightTons": 20.6, "maxDigDepthM": 6.7, "bucketCapacityM3": 0.9}'::jsonb, 21.036, -89.643),
  ('30000000-0000-4000-8000-000000000002', 'RET-416', 'Caterpillar', '416F2',
   'Retroexcavadora 416F2', 'Retroexcavadora',
   'Retroexcavadora versátil para zanjas, carga y obra urbana.',
   'available', '{"operatingWeightTons": 8.5, "maxDigDepthM": 4.3, "bucketCapacityM3": 1.0}'::jsonb, 21.036, -89.643),
  ('30000000-0000-4000-8000-000000000003', 'GRU-25T', 'Tadano', 'GR-250N',
   'Grúa todo terreno 25 toneladas', 'Grúa',
   'Grúa compacta para izajes y maniobras en espacios de acceso limitado.',
   'available', '{"maxLoadTons": 25, "maxBoomLengthM": 30.5, "terrain": "todo terreno"}'::jsonb, 21.036, -89.643),
  ('30000000-0000-4000-8000-000000000004', 'COM-950', 'Caterpillar', '950 GC',
   'Cargador frontal 950 GC', 'Cargador',
   'Cargador frontal para acopio, carga de camiones y movimiento de materiales.',
   'available', '{"operatingWeightTons": 18.1, "bucketCapacityM3": 3.1, "payloadTons": 5.2}'::jsonb, 21.036, -89.643)
ON CONFLICT (code) DO NOTHING;

INSERT INTO machine_rates (machine_id, period, amount)
VALUES
  ('30000000-0000-4000-8000-000000000001', 'day', 6800),
  ('30000000-0000-4000-8000-000000000001', 'week', 42000),
  ('30000000-0000-4000-8000-000000000001', 'month', 165000),
  ('30000000-0000-4000-8000-000000000002', 'day', 4200),
  ('30000000-0000-4000-8000-000000000002', 'week', 26000),
  ('30000000-0000-4000-8000-000000000002', 'month', 99000),
  ('30000000-0000-4000-8000-000000000003', 'day', 14500),
  ('30000000-0000-4000-8000-000000000003', 'week', 90000),
  ('30000000-0000-4000-8000-000000000003', 'month', 350000),
  ('30000000-0000-4000-8000-000000000004', 'day', 5900),
  ('30000000-0000-4000-8000-000000000004', 'week', 36000),
  ('30000000-0000-4000-8000-000000000004', 'month', 140000)
ON CONFLICT (machine_id, period) DO NOTHING;

INSERT INTO maintenance_windows (machine_id, during, notes)
SELECT '30000000-0000-4000-8000-000000000004',
       daterange(CURRENT_DATE + 60, CURRENT_DATE + 63, '[)'),
       'Ventana de mantenimiento de demostración'
WHERE NOT EXISTS (
  SELECT 1 FROM maintenance_windows
   WHERE machine_id = '30000000-0000-4000-8000-000000000004'
     AND notes = 'Ventana de mantenimiento de demostración'
);

INSERT INTO knowledge_chunks (source, title, content)
SELECT 'seed:manual-operacion', 'Criterios iniciales de selección',
       'La selección de maquinaria debe considerar el tipo de terreno, profundidad, alcance, capacidad de carga, espacio de maniobra y duración del proyecto. Confirmar las especificaciones del fabricante y las condiciones reales de la obra antes de recomendar un equipo.'
WHERE NOT EXISTS (
  SELECT 1 FROM knowledge_chunks WHERE source = 'seed:manual-operacion'
);
