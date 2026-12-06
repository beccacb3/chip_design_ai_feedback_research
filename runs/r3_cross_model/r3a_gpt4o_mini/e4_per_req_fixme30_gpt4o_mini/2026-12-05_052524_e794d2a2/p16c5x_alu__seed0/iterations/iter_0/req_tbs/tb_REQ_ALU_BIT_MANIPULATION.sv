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

        // Release reset
        #(CLK_PERIOD) Rst = 0;
        #(CLK_PERIOD) Rst = 1;

        // Test bit masks
        test_bit_masks();
        // Test set and clear bits
        test_set_clear_bits();

        // If all tests pass
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        $finish;
    end

    // Task to test bit masks
    task test_bit_masks();
        integer i;
        reg [7:0] expected_mask;
        
        for (i = 0; i < 8; i++) begin
            // Set ALU_Op for bit masking
            ALU_Op = {4'b0000, 3'b000 + i, 1'b0}; // ALU_Op[2:0] = i, ALU_Op[3] = 0 (mask)
            DI = 8'hFF; // Input data
            CE = 1; // Enable operation
            #(CLK_PERIOD); // Wait for operation to settle
            CE = 0; // Disable operation
            
            expected_mask = 8'h01 << i; // Expected mask
            
            if (DO !== expected_mask) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected mask for bit %0d: %h, got: %h", i, expected_mask, DO);
            end
        end
    endtask

    // Task to test setting and clearing bits
    task test_set_clear_bits();
        integer i;
        reg [7:0] expected_result;

        // Test setting bits
        for (i = 0; i < 8; i++) begin
            ALU_Op = {4'b0000, 3'b000 + i, 1'b1}; // ALU_Op[3] = 1 (set)
            DI = 8'h00; // Input data
            CE = 1; // Enable operation
            #(CLK_PERIOD); // Wait for operation to settle
            CE = 0; // Disable operation
            
            expected_result = 8'h01 << i; // Expected result after setting bit
            
            if (DO !== expected_result) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected set result for bit %0d: %h, got: %h", i, expected_result, DO);
            end
        end

        // Test clearing bits
        for (i = 0; i < 8; i++) begin
            ALU_Op = {4'b0000, 3'b000 + i, 1'b0}; // ALU_Op[3] = 0 (clear)
            DI = 8'hFF; // Input data
            CE = 1; // Enable operation
            #(CLK_PERIOD); // Wait for operation to settle
            CE = 0; // Disable operation
            
            expected_result = 8'hFF & ~(8'h01 << i); // Expected result after clearing bit
            
            if (DO !== expected_result) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Expected clear result for bit %0d: %h, got: %h", i, expected_result, DO);
            end
        end
    endtask

endmodule
