using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MiniBanco.Api.Data.Migrations
{
    /// <inheritdoc />
    public partial class Transferencias : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<Guid>(
                name: "Referencia",
                table: "Movimientos",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.CreateTable(
                name: "SolicitudesIdempotentes",
                columns: table => new
                {
                    Id = table.Column<long>(type: "bigint", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    UsuarioId = table.Column<int>(type: "int", nullable: false),
                    Clave = table.Column<string>(type: "nvarchar(64)", maxLength: 64, nullable: false),
                    HashSolicitud = table.Column<string>(type: "nchar(64)", fixedLength: true, maxLength: 64, nullable: false),
                    CodigoEstado = table.Column<int>(type: "int", nullable: false),
                    CuerpoRespuesta = table.Column<string>(type: "nvarchar(max)", nullable: false),
                    CreadoUtc = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_SolicitudesIdempotentes", x => x.Id);
                    table.ForeignKey(
                        name: "FK_SolicitudesIdempotentes_Usuarios_UsuarioId",
                        column: x => x.UsuarioId,
                        principalTable: "Usuarios",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.UpdateData(
                table: "Movimientos",
                keyColumn: "Id",
                keyValue: 1L,
                column: "Referencia",
                value: null);

            migrationBuilder.UpdateData(
                table: "Movimientos",
                keyColumn: "Id",
                keyValue: 2L,
                column: "Referencia",
                value: null);

            migrationBuilder.UpdateData(
                table: "Movimientos",
                keyColumn: "Id",
                keyValue: 3L,
                column: "Referencia",
                value: null);

            migrationBuilder.UpdateData(
                table: "Movimientos",
                keyColumn: "Id",
                keyValue: 4L,
                column: "Referencia",
                value: null);

            migrationBuilder.CreateIndex(
                name: "IX_Movimientos_Referencia",
                table: "Movimientos",
                column: "Referencia");

            migrationBuilder.CreateIndex(
                name: "IX_SolicitudesIdempotentes_UsuarioId_Clave",
                table: "SolicitudesIdempotentes",
                columns: new[] { "UsuarioId", "Clave" },
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "SolicitudesIdempotentes");

            migrationBuilder.DropIndex(
                name: "IX_Movimientos_Referencia",
                table: "Movimientos");

            migrationBuilder.DropColumn(
                name: "Referencia",
                table: "Movimientos");
        }
    }
}
