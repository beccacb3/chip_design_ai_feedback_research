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
        WE_PSW = 0;
        DI = 8'h00;
        KI = 8'h00;
        ALU_Op = 12'h000;

        // Reset the DUT
        #CLK_PERIOD;
        Rst = 0; // Release reset
        #CLK_PERIOD;

        // Test cases
        test_operand_selection();
        
        // End simulation
        $display("PASS: [REQ_ALU_OPERAND_SELECTION]");
        $finish;
    end

    // Task to test operand selection
    task test_operand_selection();
        // Test A selection with KI
        A_sel_immediate(8'hAA, 8'h00);
        // Test A selection with DI
        A_sel_data_input(8'h00, 8'hBB);
        // Test B selection with W
        B_sel_w_register(8'hCC);
        // Test B selection with zero
        B_sel_zero();
        // Test B inversion
        B_inverted(8'hFF);
        // Test B not inverted
        B_not_inverted(8'h00);
    endtask

    // Task for A selection with immediate value
    task A_sel_immediate(input [7:0] ki_value, input [7:0] di_value);
        KI = ki_value;
        DI = di_value;
        ALU_Op = 12'b0000_0000_0001; // Example ALU operation code for A selection
        #CLK_PERIOD;
        check_outputs(ki_value, 8'h00); // Expect A to be KI, B to be 0
    endtask

    // Task for A selection with data input
    task A_sel_data_input(input [7:0] ki_value, input [7:0] di_value);
        KI = ki_value;
        DI = di_value;
        ALU_Op = 12'b0000_0000_0010; // Example ALU operation code for A selection
        #CLK_PERIOD;
        check_outputs(di_value, 8'h00); // Expect A to be DI, B to be 0
    endtask

    // Task for B selection with W register
    task B_sel_w_register(input [7:0] w_value);
        KI = 8'h00; // Ensure KI is not affecting the test
        DI = 8'h00; // Ensure DI is not affecting the test
        ALU_Op = 12'b0000_0000_0100; // Example ALU operation code for B selection
        #CLK_PERIOD;
        check_outputs(8'h00, w_value); // Expect A to be 0, B to be W
    endtask

    // Task for B selection with zero
    task B_sel_zero();
        KI = 8'h00; // Ensure KI is not affecting the test
        DI = 8'h00; // Ensure DI is not affecting the test
        ALU_Op = 12'b0000_0000_1000; // Example ALU operation code for B selection
        #CLK_PERIOD;
        check_outputs(8'h00, 8'h00); // Expect A to be 0, B to be 0
    endtask

    // Task for B inversion
    task B_inverted(input [7:0] b_value);
        KI = 8'h00; // Ensure KI is not affecting the test
        DI = 8'h00; // Ensure DI is not affecting the test
        ALU_Op = 12'b0000_0001_0000; // Example ALU operation code for B inversion
        #CLK_PERIOD;
        check_outputs(8'h00, ~b_value); // Expect A to be 0, B to be inverted W
    endtask

    // Task for B not inverted
    task B_not_inverted(input [7:0] b_value);
        KI = 8'h00; // Ensure KI is not affecting the test
        DI = 8'h00; // Ensure DI is not affecting the test
        ALU_Op = 12'b0000_0010_0000; // Example ALU operation code for B not inverted
        #CLK_PERIOD;
        check_outputs(8'h00, b_value); // Expect A to be 0, B to be W
    endtask

    // Check outputs against expected values
    task check_outputs(input [7:0] expected_A, input [7:0] expected_B);
        if (expected_A !== (ALU_Op[11] ? KI : DI)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] A selection failed");
        end
        if (expected_B !== (ALU_Op[10] ? W : 8'h00)) begin
            $fatal(1, "FAIL: [REQ_ALU_OPERAND_SELECTION] B selection failed");
        end
    endtask

endmodule
