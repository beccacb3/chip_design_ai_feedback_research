module tb_REQ_ALU_DIGIT_CARRY_FLAG;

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
        ALU_Op = 12'b0;
        WE_PSW = 0;
        DI = 8'b0;
        KI = 8'b0;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test reset_active
        if (DC !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] Reset did not clear DC");

        // Test digit_carry_selected
        Rst = 0; // Release reset
        CE = 1;
        ALU_Op = 12'b000000110000; // Set DC_Sel
        DI = 8'hFF; // Example input that will generate a carry
        KI = 8'h01; // Example immediate value

        // Perform addition to generate carry
        #(CLK_PERIOD); // Wait for clock edge
        if (DC !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not set when DC_Sel is active");

        // Test psw_write_enabled
        WE_PSW = 1;
        #(CLK_PERIOD); // Wait for clock edge
        if (DC !== DO[1]) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC not updated from DO[1] when WE_PSW is active");

        // Test psw_write_disabled
        WE_PSW = 0;
        #(CLK_PERIOD); // Wait for clock edge
        if (DC !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed when WE_PSW is inactive");

        // Test clock_disabled
        CE = 0;
        #(CLK_PERIOD); // Wait for clock edge
        if (DC !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_DIGIT_CARRY_FLAG] DC changed when CE is low");

        // End of tests
        $display("PASS: [REQ_ALU_DIGIT_CARRY_FLAG]");
        $finish;
    end

endmodule
