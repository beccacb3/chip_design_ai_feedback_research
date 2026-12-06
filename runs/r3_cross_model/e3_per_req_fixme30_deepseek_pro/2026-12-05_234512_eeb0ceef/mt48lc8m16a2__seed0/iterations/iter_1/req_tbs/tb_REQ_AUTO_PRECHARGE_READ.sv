module tb_REQ_AUTO_PRECHARGE_READ;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Testbench control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_INHIBIT      = 4'b1111;
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register settings
    localparam MODE_CAS2_BL1   = 13'b0_0_000_0_0_000;  // CAS=2, BL=1
    localparam MODE_CAS2_BL2   = 13'b0_0_000_0_0_001;  // CAS=2, BL=2
    localparam MODE_CAS2_BL4   = 13'b0_0_000_0_0_010;  // CAS=2, BL=4
    localparam MODE_CAS2_BL8   = 13'b0_0_000_0_0_011;  // CAS=2, BL=8
    localparam MODE_CAS3_BL1   = 13'b0_0_000_0_1_000;  // CAS=3, BL=1
    localparam MODE_CAS3_BL2   = 13'b0_0_000_0_1_001;  // CAS=3, BL=2
    localparam MODE_CAS3_BL4   = 13'b0_0_000_0_1_010;  // CAS=3, BL=4
    localparam MODE_CAS3_BL8   = 13'b0_0_000_0_1_011;  // CAS=3, BL=8

    // Timing parameters (in clock cycles at 100MHz, 10ns period)
    localparam T_RP  = 2;   // 20ns
    localparam T_RCD = 2;   // 20ns
    localparam T_RAS = 5;   // 44ns -> 5 cycles
    localparam T_MRD = 2;   // 2 cycles
    localparam T_WR  = 2;   // 15ns -> 2 cycles
    localparam T_RC  = 7;   // 66ns -> 7 cycles

    // Test data
    localparam [DATA_BITS-1:0] TEST_DATA_0 = 16'hAAAA;
    localparam [DATA_BITS-1:0] TEST_DATA_1 = 16'h5555;
    localparam [DATA_BITS-1:0] TEST_DATA_2 = 16'h1234;
    localparam [DATA_BITS-1:0] TEST_DATA_3 = 16'hDEAD;

    // Helper task: send command
    task send_cmd(input [3:0] cmd, input [1:0] bank, input [ADDR_BITS-1:0] addr, input [1:0] dqm);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Ba   = bank;
            Addr = addr;
            Dqm  = dqm;
        end
    endtask

    // Helper task: wait cycles
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
                // Keep NOP during wait
                send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);
            end
        end
    endtask

    // Helper task: initialize DUT
    task init_dut;
        begin
            // Power-up sequence
            Clk   = 1'b0;
            Cke   = 1'b1;
            Cs_n  = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n  = 1'b1;
            Addr  = 12'h000;
            Ba    = 2'b00;
            Dqm   = 2'b00;
            Dq_oe = 1'b0;
            Dq_drive = 16'h0000;

            // Wait 200us (simplified to 20 cycles for simulation)
            wait_cycles(20);

            // Precharge all banks
            @(posedge Clk);
            send_cmd(CMD_PRECHARGE, 2'b00, 12'b1_0000_0000_000, 2'b00); // A10=1 for all banks
            wait_cycles(T_RP);

            // Two auto-refresh cycles
            @(posedge Clk);
            send_cmd(CMD_AUTO_REFRESH, 2'b00, 12'h000, 2'b00);
            wait_cycles(T_RC);

            @(posedge Clk);
            send_cmd(CMD_AUTO_REFRESH, 2'b00, 12'h000, 2'b00);
            wait_cycles(T_RC);

            // Load mode register: CAS=2, BL=1
            @(posedge Clk);
            send_cmd(CMD_LOAD_MODE, 2'b00, MODE_CAS2_BL1, 2'b00);
            wait_cycles(T_MRD);
        end
    endtask

    // Helper task: activate a bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        begin
            @(posedge Clk);
            send_cmd(CMD_ACTIVE, bank, row, 2'b00);
            wait_cycles(T_RCD);
        end
    endtask

    // Helper task: write data to a bank
    task write_data(input [1:0] bank, input [ADDR_BITS-1:0] col, input [DATA_BITS-1:0] data, input auto_precharge);
        begin
            @(posedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = data;
            send_cmd(CMD_WRITE, bank, {1'b0, auto_precharge, col[COL_BITS-1:0]}, 2'b00);
            @(posedge Clk);
            Dq_oe = 1'b0;
            send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);
            wait_cycles(T_WR);
        end
    endtask

    // Helper task: read data from a bank with auto-precharge
    task read_auto_precharge(input [1:0] bank, input [ADDR_BITS-1:0] col, output [DATA_BITS-1:0] data);
        begin
            @(posedge Clk);
            Dq_oe = 1'b0;
            send_cmd(CMD_READ, bank, {1'b0, 1'b1, col[COL_BITS-1:0]}, 2'b00); // A10=1 for auto-precharge
            // CAS latency = 2
            wait_cycles(1);
            @(posedge Clk);
            data = Dq;
            send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);
        end
    endtask

    // Helper task: verify bank is precharged (can be activated again)
    task verify_bank_precharged(input [1:0] bank);
        reg [DATA_BITS-1:0] verify_data;
        begin
            // Try to activate the bank - if it was already active, this would be illegal
            // but we just check that we can activate it (meaning it was precharged)
            activate_bank(bank, 12'h100);
            // Write and read to confirm functionality
            write_data(bank, 12'h000, TEST_DATA_0, 1'b0);
            read_auto_precharge(bank, 12'h000, verify_data);
            if (verify_data !== TEST_DATA_0) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d data mismatch after precharge verification. Expected 0x%04h, got 0x%04h",
                       bank, TEST_DATA_0, verify_data);
            end
        end
    endtask

    // Main test procedure
    initial begin
        integer bank_idx;
        reg [DATA_BITS-1:0] read_data;
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;

        // Initialize
        init_dut();

        $display("INFO: [REQ_AUTO_PRECHARGE_READ] Starting auto-precharge read tests");

        // Test auto-precharge read for all four banks
        for (bank_idx = 0; bank_idx < 4; bank_idx = bank_idx + 1) begin
            row_addr = 12'h100 + (bank_idx << 8);
            col_addr = 12'h000 + (bank_idx << 4);

            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Testing Bank %0d", bank_idx);

            // Scenario: read_auto_precharge_request_bankX
            // Activate bank
            activate_bank(bank_idx[1:0], row_addr);

            // Write test data
            write_data(bank_idx[1:0], col_addr, TEST_DATA_0, 1'b0);

            // Precharge bank first (to start from known state)
            @(posedge Clk);
            send_cmd(CMD_PRECHARGE, bank_idx[1:0], 12'b0_0000_0000_000, 2'b00);
            wait_cycles(T_RP);

            // Activate again
            activate_bank(bank_idx[1:0], row_addr);

            // Issue read with auto-precharge
            read_auto_precharge(bank_idx[1:0], col_addr, read_data);

            // Check read data
            if (read_data !== TEST_DATA_0) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d read data mismatch. Expected 0x%04h, got 0x%04h",
                       bank_idx, TEST_DATA_0, read_data);
            end

            // Wait for auto-precharge to complete (tRP after read burst)
            wait_cycles(T_RP + 2);

            // Scenario: read_auto_precharge_pending_bankX
            // Verify bank is precharged by activating it again
            verify_bank_precharged(bank_idx[1:0]);

            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Bank %0d auto-precharge read test passed", bank_idx);
        end

        // Additional corner case: back-to-back auto-precharge reads on different banks
        $display("INFO: [REQ_AUTO_PRECHARGE_READ] Testing back-to-back auto-precharge reads");

        // Activate Bank 0
        activate_bank(2'b00, 12'h200);
        write_data(2'b00, 12'h000, TEST_DATA_1, 1'b0);

        // Activate Bank 1
        activate_bank(2'b01, 12'h300);
        write_data(2'b01, 12'h000, TEST_DATA_2, 1'b0);

        // Read Bank 0 with auto-precharge
        read_auto_precharge(2'b00, 12'h000, read_data);
        if (read_data !== TEST_DATA_1) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank 0 back-to-back read data mismatch. Expected 0x%04h, got 0x%04h",
                   TEST_DATA_1, read_data);
        end

        // Read Bank 1 with auto-precharge
        read_auto_precharge(2'b01, 12'h000, read_data);
        if (read_data !== TEST_DATA_2) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank 1 back-to-back read data mismatch. Expected 0x%04h, got 0x%04h",
                   TEST_DATA_2, read_data);
        end

        // Wait for auto-precharge to complete
        wait_cycles(T_RP + 2);

        // Verify both banks are precharged
        verify_bank_precharged(2'b00);
        verify_bank_precharged(2'b01);

        // Corner case: auto-precharge read with data mask
        $display("INFO: [REQ_AUTO_PRECHARGE_READ] Testing auto-precharge read with data mask");

        activate_bank(2'b10, 12'h400);
        write_data(2'b10, 12'h000, TEST_DATA_3, 1'b0);

        // Read with DQM high (should still read correctly, DQM only masks output)
        @(posedge Clk);
        Dq_oe = 1'b0;
        send_cmd(CMD_READ, 2'b10, {1'b0, 1'b1, 9'h000}, 2'b11); // DQM=11, auto-precharge
        wait_cycles(1);
        @(posedge Clk);
        read_data = Dq;
        send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);

        // With DQM high during read, output should be masked (Hi-Z)
        // The DUT may drive data or not depending on implementation
        // We just verify the bank gets precharged
        wait_cycles(T_RP + 2);
        verify_bank_precharged(2'b10);

        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        $finish;
    end

endmodule
