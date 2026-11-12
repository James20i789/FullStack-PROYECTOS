package com.restaurante.dto;

import java.util.List;

public class PedidoRequestDTO {
    private Long mesaId;
    private List<ItemPedidoDTO> items;

    public Long getMesaId() { return mesaId; }
    public void setMesaId(Long mesaId) { this.mesaId = mesaId; }
    public List<ItemPedidoDTO> getItems() { return items; }
    public void setItems(List<ItemPedidoDTO> items) { this.items = items; }
}

class ItemPedidoDTO {
    private Long platoId;
    private Integer cantidad;

    public Long getPlatoId() { return platoId; }
    public void setPlatoId(Long platoId) { this.platoId = platoId; }
    public Integer getCantidad() { return cantidad; }
    public void setCantidad(Integer cantidad) { this.cantidad = cantidad; }
}
