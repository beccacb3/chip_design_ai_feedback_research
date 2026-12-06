module tb_REQ_ALU_OPERAND_SELECTION;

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
        #(CLK_PERIOD) Rst = 1; // Assert reset again to ensure initialization

        // Test cases
        test_operand_selection();
        
        // End simulation
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end

    // Task to test operand selection
    task test_operand_selection();
        reg [7:0] expected_A;
        reg [7:0] expected_B;

        // Test case: A_Sel = 1 (select KI), B_Sel = 1 (select W), B_Inv = 0
        KI = 8'hAA; // Immediate value
        DI = 8'h55; // Data input
        ALU_Op = 12'b1100_0000_0000; // A_Sel = 1, B_Sel = 1
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = KI; // A should be KI
        expected_B = W;  // B should be W
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 0 (select DI), B_Sel = 1 (select W), B_Inv = 0
        ALU_Op = 12'b0100_0000_0000; // A_Sel = 0, B_Sel = 1
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A should be DI
        expected_B = W;  // B should be W
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 1 (select KI), B_Sel = 0 (select 0), B_Inv = 0
        ALU_Op = 12'b1100_0000_0000; // A_Sel = 1, B_Sel = 0
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = KI; // A should be KI
        expected_B = 8'b0; // B should be 0
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 0 (select DI), B_Sel = 0 (select 0), B_Inv = 0
        ALU_Op = 12'b0100_0000_0000; // A_Sel = 0, B_Sel = 0
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A should be DI
        expected_B = 8'b0; // B should be 0
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 1 (select KI), B_Sel = 1 (select W), B_Inv = 1
        ALU_Op = 12'b1100_0000_0001; // A_Sel = 1, B_Sel = 1, B_Inv = 1
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = KI; // A should be KI
        expected_B = ~W; // B should be inverted W
        check_outputs(expected_A, expected_B);

        // Test case: A_Sel = 0 (select DI), B_Sel = 1 (select W), B_Inv = 1
        ALU_Op = 12'b0100_0000_0001; // A_Sel = 0, B_Sel = 1, B_Inv = 1
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A should be DI
        expected_B = ~W; // B should be inverted W
        check_outputs(expected_A, expected_B);
    endtask

    // Task to check outputs
    task check_outputs(input [7:0] expected_A, input [7:0] expected_B);
        // Check operand A
        if (DO !== expected_A) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Expected A = %h, got A = %h", expected_A, DO);
        end
        // Check operand B
        if (DO !== expected_B) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Expected B = %h, got B = %h", expected_B, DO);
        end
    endtask

endmodule
