CREATE OR REPLACE PROCEDURE sp_registrar_pedido_restaurante (
    p_mesa_id       IN  rest_mesas.mesa_id%TYPE,
    p_mozo_codigo   IN  rest_pedidos.mozo_codigo%TYPE,
    p_items         IN  t_lista_items_tab,
    p_pedido_id_out OUT rest_pedidos.pedido_id%TYPE,
    p_codigo_resp   OUT NUMBER,
    p_mensaje_resp  OUT VARCHAR2
) IS
    v_estado_mesa    rest_mesas.estado%TYPE;
    v_precio_plato   rest_platos.precio_unit%TYPE;
    v_stock_actual   rest_platos.stock_diario%TYPE;
    v_plato_activo   rest_platos.activo%TYPE;
    v_nombre_plato   rest_platos.nombre%TYPE;
    
    v_subtotal_acum  NUMBER(10, 2) := 0;
    v_subtotal_linea NUMBER(10, 2) := 0;
    v_igv            NUMBER(10, 2) := 0;
    v_total          NUMBER(10, 2) := 0;
    c_tasa_igv       CONSTANT NUMBER := 0.18;

    e_lista_vacia    EXCEPTION;
    e_mesa_no_disp   EXCEPTION;
    e_plato_inactivo EXCEPTION;
BEGIN
    IF p_items IS NULL OR p_items.COUNT = 0 THEN
        RAISE e_lista_vacia;
    END IF;

    SELECT estado 
      INTO v_estado_mesa
      FROM rest_mesas
     WHERE mesa_id = p_mesa_id
       FOR UPDATE;

    IF v_estado_mesa NOT IN ('DISPONIBLE', 'OCUPADA') THEN
        RAISE e_mesa_no_disp;
    END IF;

    INSERT INTO rest_pedidos (mesa_id, mozo_codigo, estado)
    VALUES (p_mesa_id, p_mozo_codigo, 'EN_COCINA')
    RETURNING pedido_id INTO p_pedido_id_out;

    FOR i IN 1 .. p_items.COUNT LOOP
        SELECT nombre, precio_unit, stock_diario, activo
          INTO v_nombre_plato, v_precio_plato, v_stock_actual, v_plato_activo
          FROM rest_platos
         WHERE plato_id = p_items(i).plato_id
           FOR UPDATE;

        IF v_plato_activo <> 'S' THEN
            RAISE_APPLICATION_ERROR(-20002, 'El plato "' || v_nombre_plato || '" no está activo en carta.');
        END IF;

        IF v_stock_actual < p_items(i).cantidad THEN
            RAISE_APPLICATION_ERROR(-20001, 'Stock insuficiente para el plato: ' || v_nombre_plato);
        END IF;

        v_subtotal_linea := ROUND(v_precio_plato * p_items(i).cantidad, 2);
        v_subtotal_acum  := v_subtotal_acum + v_subtotal_linea;

        INSERT INTO rest_pedido_detalle (
            pedido_id, plato_id, cantidad, precio_venta, subtotal_lin
        ) VALUES (
            p_pedido_id_out, p_items(i).plato_id, p_items(i).cantidad, v_precio_plato, v_subtotal_linea
        );

        UPDATE rest_platos
           SET stock_diario = stock_diario - p_items(i).cantidad
         WHERE plato_id = p_items(i).plato_id;
    END LOOP;

    v_igv   := ROUND(v_subtotal_acum * c_tasa_igv, 2);
    v_total := v_subtotal_acum + v_igv;

    UPDATE rest_pedidos
       SET subtotal = v_subtotal_acum,
           igv      = v_igv,
           total    = v_total
     WHERE pedido_id = p_pedido_id_out;

    UPDATE rest_mesas
       SET estado = 'OCUPADA'
     WHERE mesa_id = p_mesa_id;

    COMMIT;

    p_codigo_resp  := 0;
    p_mensaje_resp := 'Pedido #' || p_pedido_id_out || ' registrado correctamente. Total: ' || v_total;

EXCEPTION
    WHEN e_lista_vacia THEN
        ROLLBACK;
        p_codigo_resp  := -101;
        p_mensaje_resp := 'Error de validación: El pedido no contiene platos.';
    WHEN e_mesa_no_disp THEN
        ROLLBACK;
        p_codigo_resp  := -103;
        p_mensaje_resp := 'Error operativo: La mesa seleccionada no está disponible.';
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END sp_registrar_pedido_restaurante;
/
