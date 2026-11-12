package com.restaurante.exception;

import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.sql.SQLException;
import java.util.HashMap;
import java.util.Map;

@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler({DataAccessException.class, SQLException.class})
    public ResponseEntity<Map<String, Object>> handleDatabaseException(Exception ex) {
        Map<String, Object> errorResponse = new HashMap<>();
        HttpStatus status = HttpStatus.INTERNAL_SERVER_ERROR;
        String mensajeUsuario = "Error interno en la base de datos del restaurante.";

        Throwable rootCause = ex.getCause();
        SQLException sqlEx = null;

        while (rootCause != null) {
            if (rootCause instanceof SQLException) {
                sqlEx = (SQLException) rootCause;
                break;
            }
            rootCause = rootCause.getCause();
        }

        if (sqlEx != null) {
            int errorCode = sqlEx.getErrorCode();
            String fullMessage = sqlEx.getMessage();

            if (errorCode >= 20000 && errorCode <= 20999) {
                status = HttpStatus.BAD_REQUEST;
                mensajeUsuario = fullMessage.contains("ORA-" + errorCode + ":") 
                    ? fullMessage.substring(fullMessage.indexOf(":") + 1).trim() 
                    : fullMessage;
            } else if (errorCode == 1) {
                status = HttpStatus.CONFLICT;
                mensajeUsuario = "El registro ya existe en el sistema.";
            } else if (errorCode == 2291 || errorCode == 2292) {
                status = HttpStatus.BAD_REQUEST;
                mensajeUsuario = "Error de relación de integridad referencial.";
            }
        }

        errorResponse.put("codigoHttp", status.value());
        errorResponse.put("error", status.getReasonPhrase());
        errorResponse.put("mensaje", mensajeUsuario);

        return ResponseEntity.status(status).body(errorResponse);
    }
}
