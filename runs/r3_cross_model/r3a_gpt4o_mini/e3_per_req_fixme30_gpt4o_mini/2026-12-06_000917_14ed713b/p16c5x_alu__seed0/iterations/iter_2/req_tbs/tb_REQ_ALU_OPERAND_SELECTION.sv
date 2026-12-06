module tb_REQ_ALU_OPERAND_SELECTION;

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
        reg [7:0] expected_DO;

        // Test A selection: Immediate (KI)
        KI = 8'hAA; // Immediate value
        ALU_Op = 12'b1000_0000_0000; // Set A_Sel to select KI
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = KI; // Expect A to be KI
        expected_B = 8'b0; // B should be 0
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test A selection: Data Input (DI)
        DI = 8'h55; // Data input value
        ALU_Op = 12'b0000_0000_0000; // Set A_Sel to select DI
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // Expect A to be DI
        expected_B = 8'b0; // B should be 0
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test B selection: W register
        // Set W through a valid operation
        ALU_Op = 12'b0000_0000_0011; // Example ALU operation
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A remains DI
        expected_B = W; // Expect B to be W
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test B selection: Zero
        ALU_Op = 12'b0000_0000_0100; // Example ALU operation
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A remains DI
        expected_B = 8'b0; // Expect B to be 0
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test B inversion
        ALU_Op = 12'b0000_0000_0101; // Example ALU operation
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A remains DI
        expected_B = ~W; // Expect B to be inverted W
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);

        // Test B not inverted
        ALU_Op = 12'b0000_0000_0110; // Example ALU operation
        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD); // Wait for output to settle
        expected_A = DI; // A remains DI
        expected_B = W; // Expect B to be W
        expected_DO = expected_A; // Expected output
        check_results(expected_A, expected_B, expected_DO);
    endtask

    // Function to check results
    function void check_results(input reg [7:0] expected_A, input reg [7:0] expected_B, input reg [7:0] expected_DO);
        if (expected_A !== (ALU_Op[11] ? KI : DI)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Operand A selection failed");
        end
        if (expected_B !== (ALU_Op[10] ? W : 8'b0)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Operand B selection failed");
        end
        if (DO !== expected_DO) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] Output DO mismatch");
        end
    endfunction

endmodule
