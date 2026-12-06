module tb_P16C5x_ALU;

    // Parameters
    localparam CLK_PERIOD = 10;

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
        #CLK_PERIOD;
        Rst = 0;
        #CLK_PERIOD;

        // Test cases
        test_addition();
        test_bitwise_operations();
        test_shift_operations();
        test_bit_manipulation();
        test_flags();
        
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task for addition
    task test_addition();
        reg [7:0] expected_result;
        // Test addition
        DI = 8'h1A; // Operand 1
        KI = 8'h05; // Operand 2
        ALU_Op = 12'b000000000001; // ALU operation for addition
        CE = 1; WE_PSW = 1; // Enable clock and write
        #CLK_PERIOD; // Wait for operation to complete
        #CLK_PERIOD; // Additional wait for output to stabilize

        expected_result = DI + KI; // Correct expected result
        check_result(expected_result);
        
        // Check carry flag
        if (C !== 1'b0) $fatal(1, "FAIL: Carry flag should not be set for addition without overflow");
    endtask

    // Task for bitwise operations
    task test_bitwise_operations();
        reg [7:0] expected_result;
        // Test AND operation
        DI = 8'hF0; // Operand 1
        KI = 8'h0F; // Operand 2
        ALU_Op = 12'b000000000010; // ALU operation for AND
        CE = 1; WE_PSW = 1;
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        expected_result = DI & KI;
        check_result(expected_result);

        // Test OR operation
        ALU_Op = 12'b000000000011; // ALU operation for OR
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        expected_result = DI | KI;
        check_result(expected_result);

        // Test XOR operation
        ALU_Op = 12'b000000000100; // ALU operation for XOR
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        expected_result = DI ^ KI;
        check_result(expected_result);

        // Test NOT operation
        ALU_Op = 12'b000000000101; // ALU operation for NOT
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        expected_result = ~DI;
        check_result(expected_result);
    endtask

    // Task for shift operations
    task test_shift_operations();
        reg [7:0] expected_result;
        // Test left shift
        DI = 8'h01; // Operand
        ALU_Op = 12'b000000000110; // ALU operation for left shift
        CE = 1; WE_PSW = 1;
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        expected_result = DI << 1;
        check_result(expected_result);

        // Test right shift
        ALU_Op = 12'b000000000111; // ALU operation for right shift
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        expected_result = DI >> 1;
        check_result(expected_result);
    endtask

    // Task for bit manipulation
    task test_bit_manipulation();
        reg [7:0] expected_result;
        // Test setting a bit
        DI = 8'h00; // Clear
        ALU_Op = 12'b000000001000; // ALU operation for setting bit 3
        KI = 8'h03; // Bit mask
        CE = 1; WE_PSW = 1;
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        expected_result = DI | (1 << 3);
        check_result(expected_result);

        // Test clearing a bit
        ALU_Op = 12'b000000001001; // ALU operation for clearing bit 3
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        expected_result = expected_result & ~(1 << 3);
        check_result(expected_result);
    endtask

    // Task for checking flags
    task test_flags();
        // Test Zero flag
        DI = 8'h00; // Result should be zero
        ALU_Op = 12'b000000000001; // ALU operation for addition
        KI = 8'h00; // Add zero
        CE = 1; WE_PSW = 1;
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        if (!Z) $fatal(1, "FAIL: Zero flag not set correctly for zero result");

        // Test Carry flag
        DI = 8'hFF; // Max value
        KI = 8'h01; // Add one
        ALU_Op = 12'b000000000001; // ALU operation for addition
        CE = 1; WE_PSW = 1;
        #CLK_PERIOD; 
        #CLK_PERIOD; // Additional wait for output to stabilize

        if (!C) $fatal(1, "FAIL: Carry flag should be set for overflow");
    endtask

    // Function to check results
    function void check_result(input [7:0] expected);
        if (DO !== expected) begin
            $fatal(1, "FAIL: Expected DO = %h, got %h", expected, DO);
        end
    endfunction

endmodule
