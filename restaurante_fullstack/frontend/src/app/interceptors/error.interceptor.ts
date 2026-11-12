import { HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { catchError, throwError } from 'rxjs';

export const errorInterceptor: HttpInterceptorFn = (req, next) => {
  return next(req).pipe(
    catchError((error: HttpErrorResponse) => {
      let mensajeError = 'Ocurrió un error inesperado en el servidor.';

      if (error.error && error.error.mensaje) {
        mensajeError = error.error.mensaje;
      } else if (error.status === 401) {
        mensajeError = 'Sesión expirada o no autorizada.';
      } else if (error.status === 403) {
        mensajeError = 'No cuenta con los permisos necesarios.';
      }

      console.error('[Error de Sistema]', mensajeError);
      return throwError(() => new Error(mensajeError));
    })
  );
};
