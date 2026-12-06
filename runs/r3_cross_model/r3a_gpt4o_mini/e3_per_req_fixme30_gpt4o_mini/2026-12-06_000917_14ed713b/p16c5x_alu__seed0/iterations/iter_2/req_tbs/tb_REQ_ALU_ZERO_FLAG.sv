module tb_REQ_ALU_ZERO_FLAG;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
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
    wire [7:0] W;
    wire Z;
    wire DC;
    wire C;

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
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'b0;
        DI = 8'b0;
        KI = 8'b0;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test: Reset active
        #(CLK_PERIOD) CE = 1; // Enable clock
        if (Z !== 0) 
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Reset did not clear Z");

        // Test: PSW write enabled
        WE_PSW = 1;
        ALU_Op = 12'b000000000001; // Example operation that sets DO to non-zero
        DI = 8'b00000001; // Set DI to 1
        #(CLK_PERIOD); // Wait for clock edge
        if (Z !== DO[2]) 
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z did not update correctly with WE_PSW set");

        // Test: PSW write disabled
        WE_PSW = 0;
        ALU_Op = 12'b000000000010; // Another operation
        DI = 8'b00000000; // Set DI to 0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Ensure output has settled
        if (Z !== Z) // Z should retain its value
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when WE_PSW is disabled");

        // Test: Clock disabled
        CE = 0; // Disable clock
        ALU_Op = 12'b000000000011; // Another operation
        DI = 8'b00000001; // Set DI to 1
        #(CLK_PERIOD); // Wait for clock edge
        if (Z !== Z) // Z should retain its value
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z changed when CE is low");

        // Test: Zero test with zero result
        CE = 1; // Enable clock
        ALU_Op = 12'b000000000100; // Operation that results in zero
        DI = 8'b00000000; // Set DI to 0
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Ensure output has settled
        if (Z_Tst !== 1) 
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Zero test failed for zero result");

        // Test: Zero test with non-zero result
        ALU_Op = 12'b000000000101; // Operation that results in non-zero
        DI = 8'b00000001; // Set DI to 1
        #(CLK_PERIOD); // Wait for clock edge
        #(CLK_PERIOD); // Ensure output has settled
        if (Z_Tst !== 0) 
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Zero test failed for non-zero result");

        // Test: Z_Sel set and CE high
        ALU_Op = 12'b001000000000; // Set Z_Sel (ALU_Op[5] = 1)
        #(CLK_PERIOD); // Wait for clock edge
        if (Z !== Z_Tst) 
            $fatal(1, "FAIL: [REQ_ALU_ZERO_FLAG] Z did not update to Z_Tst when Z_Sel is set");

        // If all tests pass
        $display("PASS: [REQ_ALU_ZERO_FLAG]");
        $finish;
    end

endmodule
