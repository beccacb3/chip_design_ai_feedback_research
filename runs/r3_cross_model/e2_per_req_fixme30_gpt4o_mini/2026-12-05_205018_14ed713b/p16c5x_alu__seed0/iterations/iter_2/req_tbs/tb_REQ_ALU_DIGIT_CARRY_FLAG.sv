module tb_REQ_ALU_DIGIT_CARRY_FLAG;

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
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test reset behavior
        if (DC !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be 0 after reset");

        // Test digit carry flag selection
        CE = 1;
        ALU_Op = 12'b000000110000; // Set DC_Sel (ALU_Op[5] & ALU_Op[4]) to 1
        DI = 8'hF0; // Example input
        KI = 8'h0F; // Example immediate value

        // Simulate addition to generate carry
        #(CLK_PERIOD) 
        ALU_Op = 12'b000000000001; // Example ALU operation for addition
        #(CLK_PERIOD) // Wait for the operation to settle

        // Check if DC is set to C3 after addition
        if (DC !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be set to C3 after addition with carry");

        // Test PSW write enabled
        WE_PSW = 1;
        #(CLK_PERIOD) 
        if (DC !== DO[1]) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should be set to DO[1] when WE_PSW is enabled");

        // Test PSW write disabled
        WE_PSW = 0;
        #(CLK_PERIOD) 
        if (DC !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should retain its value when WE_PSW is disabled");

        // Test clock disabled
        CE = 0;
        #(CLK_PERIOD) 
        if (DC !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC should retain its value when CE is low");

        // End of tests
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end

endmodule
