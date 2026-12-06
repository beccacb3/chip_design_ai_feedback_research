module tb_REQ_ALU_CARRY_FLAG;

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

        // Wait for a clock cycle
        @(posedge Clk);
        
        // Test reset_active
        Rst = 1;
        @(posedge Clk);
        Rst = 0;
        @(posedge Clk);
        if (C !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C");

        // Test carry_from_addition
        CE = 1;
        ALU_Op = 12'b000000000001; // Example ALU operation for addition
        DI = 8'b00000001; // Operand 1
        KI = 8'b00000001; // Operand 2
        @(posedge Clk);
        if (C !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from addition");

        // Test psw_write_enabled
        WE_PSW = 1;
        @(posedge Clk);
        // Check that C holds its value when WE_PSW is enabled
        if (C !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not held when WE_PSW is enabled");

        // Test psw_write_disabled
        WE_PSW = 0;
        @(posedge Clk);
        // Check that C still holds its value when WE_PSW is disabled
        if (C !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should hold when WE_PSW is disabled");

        // Test clock_disabled
        CE = 0;
        @(posedge Clk);
        // Check that C holds its value when CE is low
        if (C !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should hold when CE is low");

        // Test carry_from_shift_right
        CE = 1;
        ALU_Op = 12'b000000000010; // Example ALU operation for shift right
        DI = 8'b00000010; // Operand for shift
        @(posedge Clk);
        if (C !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from shift right");

        // Test carry_from_shift_left
        ALU_Op = 12'b000000000011; // Example ALU operation for shift left
        DI = 8'b10000000; // Operand for shift (MSB is 1)
        @(posedge Clk);
        if (C !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from shift left");

        // End of tests
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        $finish;
    end

endmodule
