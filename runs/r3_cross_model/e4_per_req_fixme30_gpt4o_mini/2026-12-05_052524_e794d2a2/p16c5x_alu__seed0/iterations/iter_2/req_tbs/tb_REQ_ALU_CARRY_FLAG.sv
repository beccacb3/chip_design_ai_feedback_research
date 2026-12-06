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

        // Reset DUT
        #(CLK_PERIOD) Rst = 0; // Release reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again

        // Test scenarios
        test_reset_active();
        test_carry_from_addition();
        test_psw_write_enabled();
        test_psw_write_disabled();
        test_clock_disabled();
        test_carry_from_shift_right();
        test_carry_from_shift_left();

        // If all tests pass
        $display("PASS: [REQ_ALU_CARRY_FLAG]");
        $finish;
    end

    // Test tasks
    task test_reset_active();
        Rst = 1; // Assert reset
        #(CLK_PERIOD);
        if (C !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Reset did not clear C.");
        Rst = 0; // Deassert reset
    endtask

    task test_carry_from_addition();
        Rst = 0; // Ensure reset is deasserted
        #(CLK_PERIOD); // Wait for reset to settle
        CE = 1;
        ALU_Op = 12'b000000000001; // ALU operation for addition
        DI = 8'b11111111; // Operand 1
        KI = 8'b00000001; // Operand 2
        #(CLK_PERIOD); // Wait for operation to complete
        if (C !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from addition.");
    endtask

    task test_psw_write_enabled();
        Rst = 0; // Ensure reset is deasserted
        #(CLK_PERIOD); // Wait for reset to settle
        CE = 1;
        WE_PSW = 1; // Enable PSW write
        ALU_Op = 12'b000000000010; // ALU operation that does not affect carry
        DI = 8'b00000010; // Operand
        #(CLK_PERIOD); // Wait for operation to complete
        if (C !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should hold when WE_PSW is enabled.");
    endtask

    task test_psw_write_disabled();
        Rst = 0; // Ensure reset is deasserted
        #(CLK_PERIOD); // Wait for reset to settle
        CE = 1;
        WE_PSW = 0; // Disable PSW write
        ALU_Op = 12'b000000000011; // ALU operation that does not affect carry
        DI = 8'b00000011; // Operand
        #(CLK_PERIOD); // Wait for operation to complete
        if (C !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should hold when WE_PSW is disabled.");
    endtask

    task test_clock_disabled();
        Rst = 0; // Ensure reset is deasserted
        #(CLK_PERIOD); // Wait for reset to settle
        CE = 0; // Disable clock enable
        ALU_Op = 12'b000000000100; // ALU operation that does not affect carry
        DI = 8'b00000100; // Operand
        #(CLK_PERIOD); // Wait for operation to complete
        if (C !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry should hold when clock is disabled.");
    endtask

    task test_carry_from_shift_right();
        Rst = 0; // Ensure reset is deasserted
        #(CLK_PERIOD); // Wait for reset to settle
        CE = 1;
        ALU_Op = 12'b000000000101; // ALU operation for shift right
        DI = 8'b00000010; // Operand
        #(CLK_PERIOD); // Wait for operation to complete
        if (C !== 1'b0) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from shift right.");
    endtask

    task test_carry_from_shift_left();
        Rst = 0; // Ensure reset is deasserted
        #(CLK_PERIOD); // Wait for reset to settle
        CE = 1;
        ALU_Op = 12'b000000000110; // ALU operation for shift left
        DI = 8'b10000000; // Operand
        #(CLK_PERIOD); // Wait for operation to complete
        if (C !== 1'b1) 
            $fatal(1, "FAIL: [REQ_ALU_CARRY_FLAG] Carry not set from shift left.");
    endtask

endmodule
