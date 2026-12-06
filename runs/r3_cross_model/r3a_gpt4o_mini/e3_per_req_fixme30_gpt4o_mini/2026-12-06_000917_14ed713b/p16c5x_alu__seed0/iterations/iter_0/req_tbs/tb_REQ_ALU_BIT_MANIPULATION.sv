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
        
        // Test setting and clearing bits
        test_set_clear_bits();

        // If all tests pass
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        $finish;
    end

    // Task to test bit masking
    task test_bit_masking();
        reg [7:0] expected_U;
        reg [7:0] expected_T;

        // Test each bit mask
        for (int bit = 0; bit < 8; bit++) begin
            // Set ALU_Op for masking
            ALU_Op = {4'b0000, bit[2:0]}; // ALU_Op[2:0] = bit
            DI = 8'hFF; // Input data
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Expected mask
            expected_T = (1 << bit);
            expected_U = DI & ~expected_T; // Clear the bit

            // Check outputs
            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d mask failed. Expected U: %h, Got: %h", bit, expected_U, DO);
            end
            if (g !== expected_T[bit]) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit %0d mask test failed. Expected g: %b, Got: %b", bit, expected_T[bit], g);
            end
        end
    endtask

    // Task to test setting and clearing bits
    task test_set_clear_bits();
        reg [7:0] expected_U;

        // Test setting bits
        for (int bit = 0; bit < 8; bit++) begin
            // Set ALU_Op for setting a bit
            ALU_Op = {4'b0001, bit[2:0]}; // ALU_Op[3] = 1 for set
            DI = 8'h00; // Input data
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Expected result after setting the bit
            expected_U = DI | (1 << bit);

            // Check outputs
            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Set bit %0d failed. Expected U: %h, Got: %h", bit, expected_U, DO);
            end
        end

        // Test clearing bits
        for (int bit = 0; bit < 8; bit++) begin
            // Set ALU_Op for clearing a bit
            ALU_Op = {4'b0000, bit[2:0]}; // ALU_Op[3] = 0 for clear
            DI = 8'hFF; // Input data
            CE = 1; // Enable clock

            // Wait for clock edge
            #(CLK_PERIOD);
            CE = 0; // Disable clock

            // Expected result after clearing the bit
            expected_U = DI & ~(1 << bit);

            // Check outputs
            if (DO !== expected_U) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Clear bit %0d failed. Expected U: %h, Got: %h", bit, expected_U, DO);
            end
        end
    endtask

endmodule
