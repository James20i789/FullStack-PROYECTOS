# FullStack-PROYECTOS

Sistema de restaurante para registrar pedidos por mesa, descontar existencias del menú y calcular el total con IGV. El repositorio contiene la API en Java, la lógica de pedidos en Oracle PL/SQL y los servicios e interceptores que conectan Angular con la API.

## Estructura del repositorio

| Ruta | Contenido |
| --- | --- |
| [`restaurante_fullstack/backend/`](restaurante_fullstack/backend/) | Proyecto Maven con controladores REST, DTO, autenticación JWT, acceso JDBC y manejo de excepciones. |
| [`restaurante_fullstack/database/`](restaurante_fullstack/database/) | Scripts de Oracle para crear el esquema y el procedimiento de registro de pedidos. |
| [`restaurante_fullstack/frontend/`](restaurante_fullstack/frontend/) | Servicio de pedidos e interceptores HTTP para integrar en una aplicación Angular. |
| [`restaurante_fullstack.zip`](restaurante_fullstack.zip) | Copia comprimida de los archivos de las tres capas. |

## Tecnologías

| Capa | Tecnologías |
| --- | --- |
| API REST | Java 21, Spring Boot 3.2.5 y Maven. |
| Autenticación y autorización | Spring Security, JWT con JJWT 0.12.5 y roles `MOZO` y `ADMIN`. |
| Persistencia | Oracle Database, SQL, PL/SQL, `JdbcTemplate` y Oracle JDBC (`ojdbc11` 23.4.0.0.0). El `pom.xml` también declara Spring Data JPA. |
| Integración web | TypeScript, Angular `HttpClient`, interceptores funcionales y RxJS. |

## Cómo se registra un pedido

1. El mozo inicia sesión con `POST /api/auth/login`. El controlador valida una cuenta de demostración y emite un JWT con el rol `MOZO` y una vigencia de 24 horas.
2. `POST /api/restaurante/pedidos` recibe la mesa y los platos con sus cantidades. Spring Security verifica el token y permite los roles `MOZO` y `ADMIN`. El controlador toma el código del mozo del usuario autenticado.
3. `RestauranteService` convierte los artículos a una colección Oracle y llama a `sp_registrar_pedido_restaurante` con la mesa, el código del mozo y los artículos.
4. El procedimiento comprueba que la lista tenga artículos, bloquea la mesa y acepta los estados `DISPONIBLE` y `OCUPADA`. Crea la cabecera del pedido en estado `EN_COCINA`.
5. Por cada plato, Oracle bloquea la fila, comprueba que esté activo y que haya stock, guarda el detalle con el precio de venta y descuenta la cantidad pedida.
6. Oracle calcula el subtotal, el IGV del 18 % redondeado a dos decimales y el total. Marca la mesa como `OCUPADA` y confirma la transacción. Ante un error, revierte la operación.

## Base de datos Oracle

| Tabla | Datos que almacena |
| --- | --- |
| `rest_mesas` | Número, capacidad y estado de cada mesa. |
| `rest_platos` | Código, nombre, precio unitario, stock diario e indicador de plato activo. |
| `rest_pedidos` | Mesa, código del mozo, fecha, subtotal, IGV, total y estado del pedido. |
| `rest_pedido_detalle` | Platos de cada pedido, cantidades, precios de venta y subtotales por línea. |

`t_item_pedido_obj` representa un plato y su cantidad. `t_lista_items_tab` agrupa esos objetos para pasarlos al procedimiento. Las claves foráneas enlazan cada pedido con su mesa y cada detalle con su pedido y plato.

## API REST

| Método y ruta | Acceso | Entrada y salida |
| --- | --- | --- |
| `POST /api/auth/login` | Público | Recibe `username` y `password`. Devuelve `200` con `token` si las credenciales son válidas y `401` si son incorrectas. |
| `POST /api/restaurante/pedidos` | JWT con rol `MOZO` o `ADMIN` | Recibe `mesaId` e `items`. Devuelve `200` con `pedidoId`, `codigoRespuesta` y `mensaje` al registrar el pedido. |

Ejemplo de cuerpo JSON para un pedido. Usa los identificadores de mesa y plato de tu esquema.

```json
{
  "mesaId": 1,
  "items": [
    { "platoId": 1, "cantidad": 2 }
  ]
}
```

Envía el cuerpo con `Content-Type: application/json` y la cabecera `Authorization: Bearer <token>`. Si el procedimiento devuelve `codigoRespuesta` igual a `0`, el pedido se registró. Una lista vacía devuelve `-101` y una mesa con un estado incompatible devuelve `-103`. Ambos se traducen a HTTP `400`.

El manejador global trata las excepciones propagadas desde Oracle, como falta de stock o plato inactivo. Cuando identifica la causa SQL, traduce los errores de aplicación y de integridad referencial a `400` y los duplicados a `409`. Para errores de base de datos sin una clasificación específica devuelve `500`. Su cuerpo incluye `codigoHttp`, `error` y `mensaje`.

## Preparación local

### 1. Obtener el código

Se requiere acceso al repositorio privado para clonarlo.

```bash
git clone https://github.com/James20i789/FullStack-PROYECTOS.git
cd FullStack-PROYECTOS/restaurante_fullstack
```

### 2. Crear el esquema

Conéctate a Oracle con un usuario de esquema con permisos para crear tablas, tipos y procedimientos. La configuración publicada apunta al servicio local `XEPDB1` en el puerto `1521`. Ajusta el nombre del servicio, el host y el puerto a tu instalación.

```bash
sqlplus usuario_esquema@//localhost:1521/XEPDB1
```

Desde SQL*Plus o SQLcl, ejecuta los scripts desde la carpeta `restaurante_fullstack` en este orden.

```sql
@database/01_schema_ddl.sql
@database/02_stored_procedure.sql
SHOW ERRORS PROCEDURE sp_registrar_pedido_restaurante
```

En un esquema recién creado puedes insertar una mesa y un plato de prueba. Consulta los identificadores que genere Oracle para usarlos en la solicitud.

```sql
INSERT INTO rest_mesas (numero_mesa, capacidad)
VALUES ('M-01', 4);

INSERT INTO rest_platos (codigo, nombre, precio_unit, stock_diario)
VALUES ('P-01', 'Plato de prueba', 25.00, 10);

COMMIT;

SELECT mesa_id FROM rest_mesas WHERE numero_mesa = 'M-01';
SELECT plato_id FROM rest_platos WHERE codigo = 'P-01';
```

### 3. Configurar y compilar el backend

La compilación requiere JDK 21 y Maven. El código publicado tiene estos requisitos pendientes para compilar y arrancar.

1. Actualizar la versión de `ojdbc11` en `pom.xml`. La versión declarada (`23.4.0.0.0`) no se resuelve desde Maven Central. La versión `23.4.0.24.05` está disponible allí. [Artefacto en Maven Central](https://central.sonatype.com/artifact/com.oracle.database.jdbc/ojdbc11/23.4.0.24.05)
2. Hacer accesible `ItemPedidoDTO` desde `com.restaurante.service`. Actualmente tiene visibilidad de paquete en `com.restaurante.dto`, aunque `RestauranteService` usa sus métodos desde otro paquete.
3. Incorporar una clase de arranque en `com.restaurante` con `@SpringBootApplication` y un método `main`.

Configura la conexión con el usuario que ejecutó los scripts. Hibernate tiene `ddl-auto: none`, por lo que el esquema se prepara con los scripts de Oracle. Con los puntos anteriores resueltos, compila y arranca desde `backend`.

```bash
cd backend
export SPRING_DATASOURCE_URL='jdbc:oracle:thin:@//localhost:1521/XEPDB1'
export SPRING_DATASOURCE_USERNAME='usuario_esquema'
read -rsp 'Contraseña de Oracle: ' SPRING_DATASOURCE_PASSWORD
printf '\n'
export SPRING_DATASOURCE_PASSWORD
mvn clean compile
mvn spring-boot:run
```

Spring Boot usa el puerto `8080` por defecto.

El código incluye la cuenta de demostración y la clave de firma JWT como valores fijos. Para un despliegue, la autenticación y la clave de firma requieren configuración propia del entorno.

### 4. Integrar los archivos Angular

La carpeta `frontend` contiene tres archivos para incorporar a una aplicación Angular existente. La ejecución con Angular CLI requiere el proyecto anfitrión con su `package.json`, `angular.json` y punto de arranque.

| Archivo | Función |
| --- | --- |
| [`pedido.service.ts`](restaurante_fullstack/frontend/src/app/services/pedido.service.ts) | `PedidoService.crearPedido(mesaId, items)` envía el pedido con `HttpClient` a `http://localhost:8080/api/restaurante/pedidos`. |
| [`jwt.interceptor.ts`](restaurante_fullstack/frontend/src/app/interceptors/jwt.interceptor.ts) | Lee `jwt_token` de `localStorage` y añade la cabecera `Authorization` si hay un token. |
| [`error.interceptor.ts`](restaurante_fullstack/frontend/src/app/interceptors/error.interceptor.ts) | Usa el mensaje de la API cuando está disponible y ofrece mensajes específicos para HTTP `401` y `403`. |

En la aplicación anfitriona, registra ambos interceptores con `provideHttpClient(withInterceptors([jwtInterceptor, errorInterceptor]))`. El flujo de inicio de sesión de esa aplicación debe guardar el `token` bajo la clave `jwt_token`. Ajusta la URL de `PedidoService` al host y puerto del backend.

## AUTOR DEL REPOSITORIO

<table>
  <tr>
    <td align="center" valign="middle" width="120">
      <a href="https://github.com/James20i789"><img src="https://avatars.githubusercontent.com/u/197356014?v=4" width="92" height="92" alt="Avatar de James Rios"></a>
    </td>
    <td valign="middle">
      <strong><code> JamesRios</code></strong><br>
     Programador en formación <strong> | Desarrollo del Restaurante - FULL STACK PROCESS</strong>.
      <br><br>
      <a href="https://github.com/James20i789">@James20i789</a> · <a href="https://www.instagram.com/jamechouu.rs__/">Instagram</a> · <a href="https://web.facebook.com/james.alfredo.3979489/">Facebook</a>
    </td>
  </tr>
</table>

<sub>© 2026 James Rios</sub>
