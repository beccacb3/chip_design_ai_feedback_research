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
        CE = 0;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test reset behavior
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== 8'h00) 
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Reset did not clear DO");

        // Test addition output
        ALU_Op = 12'h000; // Assume this is the code for addition
        DI = 8'h05;
        KI = 8'h03;
        CE = 1;
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== (DI + KI)) 
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Addition output incorrect");

        // Test logical output
        ALU_Op = 12'h001; // Assume this is the code for logical AND
        DI = 8'h0F;
        KI = 8'hF0;
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== (DI & KI)) 
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Logical output incorrect");

        // Test shift output
        ALU_Op = 12'h002; // Assume this is the code for shift left
        DI = 8'h01;
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== (DI << 1)) 
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Shift output incorrect");

        // Test bit manipulation output
        ALU_Op = 12'h003; // Assume this is the code for bit set
        DI = 8'h00;
        KI = 8'h01; // Set the least significant bit
        #(CLK_PERIOD); // Wait for one clock cycle
        if (DO !== (DI | KI)) 
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Bit manipulation output incorrect");

        // If all tests pass
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        $finish;
    end

endmodule
