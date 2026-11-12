import { HttpClient } from '@angular/common/http';
import { Injectable } from '@angular/core';
import { Observable } from 'rxjs';

@Injectable({
  providedIn: 'root'
})
export class PedidoService {
  private apiUrl = 'http://localhost:8080/api/restaurante/pedidos';

  constructor(private http: HttpClient) {}

  crearPedido(mesaId: number, items: { platoId: number, cantidad: number }[]): Observable<any> {
    const payload = { mesaId, items };
    return this.http.post<any>(this.apiUrl, payload);
  }
}
