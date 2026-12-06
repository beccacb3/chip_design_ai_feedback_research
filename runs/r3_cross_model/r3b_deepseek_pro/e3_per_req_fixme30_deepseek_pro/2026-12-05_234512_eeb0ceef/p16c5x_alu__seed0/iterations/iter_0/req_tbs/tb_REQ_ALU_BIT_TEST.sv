module tb_REQ_ALU_BIT_TEST;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU uut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Task to apply reset
    task apply_reset;
        begin
            Rst    <= 1'b1;
            CE     <= 1'b0;
            ALU_Op <= 12'h000;
            WE_PSW <= 1'b0;
            DI     <= 8'h00;
            KI     <= 8'h00;
            repeat(4) @(posedge Clk);
            Rst    <= 1'b0;
            repeat(2) @(posedge Clk);
        end
    endtask

    // Task to drive inputs and wait one clock cycle
    task drive_and_wait;
        input [11:0] op;
        input        we_psw_val;
        input [7:0]  di_val;
        input [7:0]  ki_val;
        begin
            ALU_Op <= op;
            WE_PSW <= we_psw_val;
            DI     <= di_val;
            KI     <= ki_val;
            CE     <= 1'b1;
            @(posedge Clk);
            CE     <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task to check g output
    task check_g;
        input        expected;
        input string scenario;
        begin
            if (g !== expected) begin
                $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] Scenario '%s': g = %b, expected %b", scenario, g, expected);
            end
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: test_set_bit_present
        // Description: Tst=1, Set=1, tested bit in DI is 1 -> g should be 1
        // ALU_Op[8] = Tst, ALU_Op[7] = Set
        // We need to set Bit (ALU_Op[2:0]) to select a bit, and DI with that bit = 1
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            // Test all bits 0..7
            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = (8'b1 << bit_idx);
                // ALU_Op: Tst=1 (bit8), Set=1 (bit7), Bit=bit_idx (bits2:0)
                drive_and_wait({3'b000, 1'b1, 1'b1, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b1, $sformatf("test_set_bit_present bit %0d", i));
            end
        end

        // ------------------------------------------------------------
        // Scenario: test_set_bit_absent
        // Description: Tst=1, Set=1, tested bit in DI is 0 -> g should be 0
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                // Set all bits to 1, then clear the tested bit
                di_val = 8'hFF & ~(8'b1 << bit_idx);
                drive_and_wait({3'b000, 1'b1, 1'b1, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b0, $sformatf("test_set_bit_absent bit %0d", i));
            end
        end

        // ------------------------------------------------------------
        // Scenario: test_clear_bit_present
        // Description: Tst=1, Set=0, tested bit in DI is 0 -> g should be 1
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = 8'hFF & ~(8'b1 << bit_idx);
                // ALU_Op: Tst=1 (bit8), Set=0 (bit7), Bit=bit_idx
                drive_and_wait({3'b000, 1'b1, 1'b0, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b1, $sformatf("test_clear_bit_present bit %0d", i));
            end
        end

        // ------------------------------------------------------------
        // Scenario: test_clear_bit_absent
        // Description: Tst=1, Set=0, tested bit in DI is 1 -> g should be 0
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = (8'b1 << bit_idx);
                drive_and_wait({3'b000, 1'b1, 1'b0, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b0, $sformatf("test_clear_bit_absent bit %0d", i));
            end
        end

        // ------------------------------------------------------------
        // Scenario: no_test
        // Description: Tst=0 -> g should be 0 regardless of Set and DI
        // ------------------------------------------------------------
        begin
            reg [7:0] di_val;
            reg [2:0] bit_idx;
            integer   i;

            // Test with Set=1, various DI patterns
            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = 8'hFF; // all bits 1
                // ALU_Op: Tst=0 (bit8), Set=1 (bit7), Bit=bit_idx
                drive_and_wait({3'b000, 1'b0, 1'b1, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b0, $sformatf("no_test Set=1 DI=FF bit %0d", i));
            end

            // Test with Set=0, various DI patterns
            for (i = 0; i < 8; i = i + 1) begin
                bit_idx = i[2:0];
                di_val  = 8'h00; // all bits 0
                // ALU_Op: Tst=0 (bit8), Set=0 (bit7), Bit=bit_idx
                drive_and_wait({3'b000, 1'b0, 1'b0, 4'b0000, bit_idx}, 1'b0, di_val, 8'h00);
                check_g(1'b0, $sformatf("no_test Set=0 DI=00 bit %0d", i));
            end
        end

        $display("PASS: [REQ_ALU_BIT_TEST]");
        $finish;
    end

endmodule
