module tb_REQ_ALU_OUTPUT_SELECTION;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
    reg Rst;
    reg Clk;
    reg CE;
    reg [11:0] ALU_Op;
    reg WE_PSW;
    reg [7:0] DI;
    reg [7:0] KI;
    wire [7:0] DO;
    wire Z_Tst;
    wire g;
    reg [7:0] W;
    reg Z;
    reg DC;
    reg C;

    // Instantiate the DUT
    P16C5x_ALU dut (
        .Rst(Rst),
        .Clk(Clk),
        .CE(CE),
        .ALU_Op(ALU_Op),
        .WE_PSW(WE_PSW),
        .DI(DI),
        .KI(KI),
        .DO(DO),
        .Z_Tst(Z_Tst),
        .g(g),
        .W(W),
        .Z(Z),
        .DC(DC),
        .C(C)
    );

    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD / 2) Clk = ~Clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        Rst = 1;
        CE = 1;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000; // Default operation

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) check_output(8'h00); // Check after reset

        // Test addition output
        ALU_Op = 12'h000; // Assume this is the code for addition
        DI = 8'h05; // First operand
        KI = 8'h03; // Second operand
        #(CLK_PERIOD) check_output(8'h08); // Expected output: 5 + 3 = 8

        // Test logical output
        ALU_Op = 12'h001; // Assume this is the code for logical AND
        DI = 8'h0F; // First operand
        KI = 8'hF0; // Second operand
        #(CLK_PERIOD) check_output(8'h00); // Expected output: 0F AND F0 = 00

        // Test shift output
        ALU_Op = 12'h002; // Assume this is the code for shift left
        DI = 8'h01; // Operand
        #(CLK_PERIOD) check_output(8'h02); // Expected output: 01 << 1 = 02

        // Test bit manipulation output
        ALU_Op = 12'h003; // Assume this is the code for bit set
        DI = 8'h00; // Operand
        KI = 8'h01; // Set the least significant bit
        #(CLK_PERIOD) check_output(8'h01); // Expected output: Set LSB = 01

        // End of tests
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        $finish;
    end

    // Check output function
    task check_output(input [7:0] expected);
        if (DO !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Expected DO = %h, got %h", expected, DO);
        end
    endtask

endmodule
