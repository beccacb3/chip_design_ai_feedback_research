module tb_REQ_ALU_DIGIT_CARRY_FLAG;

    // Parameters
    localparam CLK_PERIOD = 10;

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

        // Wait for a clock cycle
        @(posedge Clk);
        
        // Test reset behavior
        Rst = 1;
        @(posedge Clk);
        Rst = 0;
        if (DC !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be cleared on reset");

        // Test digit carry flag selection
        CE = 1;
        ALU_Op = 12'b000000110000; // Example ALU operation that sets DC_Sel
        DI = 8'hFF; // Example input
        KI = 8'h01; // Example immediate value
        @(posedge Clk); // Wait for operation to complete
        // Ensure DO is valid before checking DC
        if (DC !== C) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be set to C3 when DC_Sel is active");

        // Test PSW write enabled
        WE_PSW = 1;
        @(posedge Clk); // Wait for operation to complete
        // Ensure DO is valid before checking DC
        if (DC !== DO[1]) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be set to DO[1] when WE_PSW is active");

        // Test PSW write disabled
        WE_PSW = 0;
        @(posedge Clk); // Wait for operation to complete
        // Ensure DO is valid before checking DC
        if (DC !== DO[1]) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should retain its value when WE_PSW is inactive");

        // Test clock disabled
        CE = 0;
        @(posedge Clk); // Wait for operation to complete
        if (DC !== DO[1]) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should retain its value when CE is low");

        // End of tests
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end

endmodule
