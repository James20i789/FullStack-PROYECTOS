package com.restaurante.service;

import com.restaurante.dto.PedidoRequestDTO;
import oracle.sql.ARRAY;
import oracle.sql.ArrayDescriptor;
import oracle.sql.STRUCT;
import oracle.sql.StructDescriptor;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.Types;
import java.util.HashMap;
import java.util.Map;

@Service
public class RestauranteService {

    private final JdbcTemplate jdbcTemplate;

    public RestauranteService(JdbcTemplate jdbcTemplate) {
        this.jdbcTemplate = jdbcTemplate;
    }

    public Map<String, Object> registrarPedidoConMozo(PedidoRequestDTO request, String mozoCodigo) {
        return jdbcTemplate.execute((Connection connection) -> {
            String sql = "{call sp_registrar_pedido_restaurante(?, ?, ?, ?, ?, ?)}";
            try (CallableStatement stmt = connection.prepareCall(sql)) {

                StructDescriptor structDesc = StructDescriptor.createDescriptor("T_ITEM_PEDIDO_OBJ", connection);
                ArrayDescriptor arrayDesc = ArrayDescriptor.createDescriptor("T_LISTA_ITEMS_TAB", connection);

                STRUCT[] structs = new STRUCT[request.getItems().size()];
                for (int i = 0; i < request.getItems().size(); i++) {
                    var item = request.getItems().get(i);
                    Object[] attributes = new Object[]{ item.getPlatoId(), item.getCantidad() };
                    structs[i] = new STRUCT(structDesc, connection, attributes);
                }

                ARRAY oracleArray = new ARRAY(arrayDesc, connection, structs);

                stmt.setLong(1, request.getMesaId());
                stmt.setString(2, mozoCodigo);
                stmt.setArray(3, oracleArray);

                stmt.registerOutParameter(4, Types.NUMERIC);
                stmt.registerOutParameter(5, Types.NUMERIC);
                stmt.registerOutParameter(6, Types.VARCHAR);

                stmt.execute();

                Map<String, Object> response = new HashMap<>();
                response.put("pedidoId", stmt.getLong(4));
                response.put("codigoRespuesta", stmt.getInt(5));
                response.put("mensaje", stmt.getString(6));
                
                return response;
            }
        });
    }
}
