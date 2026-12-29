// Imports the C reference model. SystemVerilog byte/int match C int8_t/int32_t.
package dpi_interface;

    import "DPI-C" function void npu_reference_matmul(
        input  byte a [16],
        input  byte b [16],
        output int  c [16]
    );

endpackage
