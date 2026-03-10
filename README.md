# RPG Táctico Isométrico - Alpha 2.0

Un CRPG Táctico Isométrico desarrollado en Godot 4.x, inspirado en mecánicas clásicas como Final Fantasy Tactics y Solasta: Crown of the Magister, pero estructurado rígidamente sobre las reglas del **SRD D&D 5E (Edición 2024)**.

## Características Base (Alpha 2.0)
- **Cámara Isométrica:** Sistema de cámara fija que permite la visión isométrica de 45/30 grados, con `Raycast` predictivo por Layer de colisión.
- **Generación Procedural de Mapas:** Creación de grillas 3D (Tiles) con alturas variables para planeación de combates verticales.
- **DiceRoller (Reglas 5E 2024):** Un gestor robusto en formato Singleton para matemáticas puras de D&D (Tiradas paramétricas de d20, inyección de Desventaja/Ventaja, desglosado de ataques con Hit/Miss contra Armor Class, y generador distribuido con `randi_range` libre de sesgos).
- **TurnManager y Action Economy:** 
  - Iniciativas estables que resuelven empates SRD 2024 (Player > NPC, y luego por modificador de MAX DEX).
  - Distribución por turnos de recursos de economía de acción (1 Action, 1 Bonus Action, 1 Reaction).
  - Sistema de **Movimiento Segmentado** que permite gastar pies (ft) progresivamente entre casillas.
- **UI State Machine & QoL:** 
  - Restricciones visuales de botones (HUD) que se deshabilitan o grisan si los recursos del turno se acaban.
  - Implementación de **Undo Move**: Función táctica para revertir la posición y devolver los pies de movimiento en curso (*Siempre y cuando el jugador no haya ejecutado una Acción principal como Ataque o Dash*).
  
## Requisitos
- **Engine:** Godot Engine 4.x (Testeado en 4.2+)
- **OS:** Windows / Linux / macOS
