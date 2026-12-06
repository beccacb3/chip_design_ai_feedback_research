module tb_REQ_ALU_BIT_MANIPULATION;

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
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test bit masking
        test_bit_masking();
        
        // Test setting a bit
        test_set_bit();
        
        // Test clearing a bit
        test_clear_bit();

        // If all tests pass
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        $finish;
    end

    // Task to test bit masking
    task test_bit_masking();
        integer bit;
        reg [7:0] expected_U;
        reg [7:0] expected_T;

        // Loop through each bit
        for (bit = 0; bit < 8; bit++) begin
            // Create the ALU operation for masking
            ALU_Op = {4'b0000, bit[2:0]}; // ALU_Op[2:0] = bit
            DI = 8'hFF; // Input data

            // Apply the mask
            #(CLK_PERIOD) CE = 1; // Enable clock
            #(CLK_PERIOD) CE = 0; // Disable clock

            expected_U = DI; // Initially, U should be DI
            expected_T = 8'h01 << bit; // Expected T should be 1 << bit

            // Check results
            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected U = %h, got U = %h", expected_U, DO);
            end
            if (g !== (DI & expected_T)) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected g = %h, got g = %h", (DI & expected_T), g);
            end
        end
    endtask

    // Task to test setting a bit
    task test_set_bit();
        reg [7:0] expected_U;

        // Set bit 3
        ALU_Op = 12'b0000_0000_0011; // Set operation for bit 3
        DI = 8'h00; // Input data
        KI = 8'h00; // Immediate value

        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD) CE = 0; // Disable clock

        expected_U = DI | (1 << 3); // Expected U after setting bit 3

        // Check results
        if (DO !== expected_U) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected U = %h, got U = %h", expected_U, DO);
        end
    endtask

    // Task to test clearing a bit
    task test_clear_bit();
        reg [7:0] expected_U;

        // Clear bit 2
        ALU_Op = 12'b0000_0000_0001; // Clear operation for bit 2
        DI = 8'hFF; // Input data
        KI = 8'h00; // Immediate value

        #(CLK_PERIOD) CE = 1; // Enable clock
        #(CLK_PERIOD) CE = 0; // Disable clock

        expected_U = DI & ~(1 << 2); // Expected U after clearing bit 2

        // Check results
        if (DO !== expected_U) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected U = %h, got U = %h", expected_U, DO);
        end
    endtask

endmodule
