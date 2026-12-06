module tb_REQ_ALU_OUTPUT_SELECTION;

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
        CE = 1;
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Reset the DUT
        #(CLK_PERIOD) Rst = 0; // Deassert reset
        #(CLK_PERIOD) Rst = 1; // Assert reset again
        #(CLK_PERIOD); // Wait for stabilization

        // Test output selection for addition
        test_output_addition();

        // Test output selection for logical operation
        test_output_logical();

        // Test output selection for shift operation
        test_output_shift();

        // Test output selection for bit manipulation
        test_output_bit_manip();

        // If all tests pass
        $display("PASS: [REQ_ALU_OUTPUT_SELECTION]");
        $finish;
    end

    // Task to test addition output
    task test_output_addition;
        reg [7:0] expected_DO;
        ALU_Op = 12'b000000000001; // ALU operation for addition
        DI = 8'h05; // Operand 1
        KI = 8'h03; // Operand 2
        #(CLK_PERIOD); // Wait for clock edge
        expected_DO = DI + KI; // Expected result
        #(CLK_PERIOD); // Wait for output to settle
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Addition output mismatch");
        end
    endtask

    // Task to test logical output
    task test_output_logical;
        reg [7:0] expected_DO;
        ALU_Op = 12'b000000000010; // ALU operation for logical AND
        DI = 8'h0F; // Operand 1
        KI = 8'hF0; // Operand 2
        #(CLK_PERIOD); // Wait for clock edge
        expected_DO = DI & KI; // Expected result
        #(CLK_PERIOD); // Wait for output to settle
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Logical output mismatch");
        end
    endtask

    // Task to test shift output
    task test_output_shift;
        reg [7:0] expected_DO;
        ALU_Op = 12'b000000000100; // ALU operation for shift left
        DI = 8'h01; // Operand
        #(CLK_PERIOD); // Wait for clock edge
        expected_DO = DI << 1; // Expected result
        #(CLK_PERIOD); // Wait for output to settle
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Shift output mismatch");
        end
    endtask

    // Task to test bit manipulation output
    task test_output_bit_manip;
        reg [7:0] expected_DO;
        ALU_Op = 12'b000000001000; // ALU operation for bit set
        DI = 8'h00; // Operand
        KI = 8'h01; // Bit to set
        #(CLK_PERIOD); // Wait for clock edge
        expected_DO = DI | KI; // Expected result
        #(CLK_PERIOD); // Wait for output to settle
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OUTPUT_SELECTION] Bit manipulation output mismatch");
        end
    endtask

endmodule
