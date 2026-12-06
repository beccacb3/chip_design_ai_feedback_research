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
    initial Clk = 1'b0;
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
    localparam [ADDR_BITS-1:0] MODE_CAS2_BL1 = 13'b0_0_000_0_0_000;
    localparam [ADDR_BITS-1:0] MODE_CAS2_BL2 = 13'b0_0_000_0_0_001;
    localparam [ADDR_BITS-1:0] MODE_CAS2_BL4 = 13'b0_0_000_0_0_010;
    localparam [ADDR_BITS-1:0] MODE_CAS2_BL8 = 13'b0_0_000_0_0_011;
    localparam [ADDR_BITS-1:0] MODE_CAS3_BL1 = 13'b0_0_000_0_1_000;
    localparam [ADDR_BITS-1:0] MODE_CAS3_BL2 = 13'b0_0_000_0_1_001;
    localparam [ADDR_BITS-1:0] MODE_CAS3_BL4 = 13'b0_0_000_0_1_010;
    localparam [ADDR_BITS-1:0] MODE_CAS3_BL8 = 13'b0_0_000_0_1_011;

    // Timing parameters (in clock cycles at 100MHz, 10ns period)
    localparam T_RP  = 3;   // 20ns -> 3 cycles to be safe
    localparam T_RCD = 3;   // 20ns -> 3 cycles to be safe
    localparam T_RAS = 5;   // 44ns -> 5 cycles
    localparam T_MRD = 3;   // 2 cycles minimum, use 3 for safety
    localparam T_WR  = 3;   // 15ns -> 3 cycles to be safe
    localparam T_RC  = 8;   // 66ns -> 8 cycles to be safe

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

    // Helper task: wait cycles with NOP
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
                send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);
            end
        end
    endtask

    // Helper task: initialize DUT with proper sequencing
    task init_dut;
        integer i;
        begin
            // Power-up: hold signals inactive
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

            // Wait 200us (simplified to 100 cycles for simulation stability)
            wait_cycles(100);

            // Precharge all banks individually to ensure clean state
            // Bank 0
            @(posedge Clk);
            send_cmd(CMD_PRECHARGE, 2'b00, 12'b0_0000_0000_000, 2'b00);
            wait_cycles(T_RP);

            // Bank 1
            @(posedge Clk);
            send_cmd(CMD_PRECHARGE, 2'b01, 12'b0_0000_0000_000, 2'b00);
            wait_cycles(T_RP);

            // Bank 2
            @(posedge Clk);
            send_cmd(CMD_PRECHARGE, 2'b10, 12'b0_0000_0000_000, 2'b00);
            wait_cycles(T_RP);

            // Bank 3
            @(posedge Clk);
            send_cmd(CMD_PRECHARGE, 2'b11, 12'b0_0000_0000_000, 2'b00);
            wait_cycles(T_RP);

            // Extra NOP cycles to ensure all banks are fully precharged
            wait_cycles(5);

            // Two auto-refresh cycles with sufficient spacing
            @(posedge Clk);
            send_cmd(CMD_AUTO_REFRESH, 2'b00, 12'h000, 2'b00);
            wait_cycles(T_RC);

            @(posedge Clk);
            send_cmd(CMD_AUTO_REFRESH, 2'b00, 12'h000, 2'b00);
            wait_cycles(T_RC);

            // Extra NOP cycles after refresh
            wait_cycles(5);

            // Load mode register: CAS=2, BL=1
            @(posedge Clk);
            send_cmd(CMD_LOAD_MODE, 2'b00, MODE_CAS2_BL1, 2'b00);
            wait_cycles(T_MRD);

            // Extra NOP cycles after mode register set
            wait_cycles(5);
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

    // Helper task: write data to a bank (no auto-precharge)
    task write_data(input [1:0] bank, input [ADDR_BITS-1:0] col, input [DATA_BITS-1:0] data);
        begin
            @(posedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = data;
            send_cmd(CMD_WRITE, bank, {1'b0, 1'b0, col[COL_BITS-1:0]}, 2'b00);
            @(posedge Clk);
            Dq_oe = 1'b0;
            send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);
            // Wait for write recovery
            wait_cycles(T_WR);
        end
    endtask

    // Helper task: precharge a specific bank
    task precharge_bank(input [1:0] bank);
        begin
            @(posedge Clk);
            send_cmd(CMD_PRECHARGE, bank, 12'b0_0000_0000_000, 2'b00);
            wait_cycles(T_RP);
        end
    endtask

    // Helper task: read data from a bank with auto-precharge
    task read_auto_precharge(input [1:0] bank, input [ADDR_BITS-1:0] col, output [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] addr_bits;
        begin
            // Build address with A10=1 for auto-precharge
            addr_bits = col;
            addr_bits[10] = 1'b1;

            @(posedge Clk);
            Dq_oe = 1'b0;
            send_cmd(CMD_READ, bank, addr_bits, 2'b00);
            // CAS latency = 2: wait one cycle, then sample on next posedge
            @(posedge Clk);
            send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);
            @(posedge Clk);
            data = Dq;
            send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);
        end
    endtask

    // Helper task: verify bank is precharged by activating it
    task verify_bank_precharged(input [1:0] bank);
        reg [DATA_BITS-1:0] verify_data;
        begin
            // Try to activate the bank - should succeed if precharged
            activate_bank(bank, 12'h100 + (bank << 8));
            // Write and read to confirm functionality
            write_data(bank, 12'h000, TEST_DATA_0);
            read_auto_precharge(bank, 12'h000, verify_data);
            if (verify_data !== TEST_DATA_0) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d data mismatch after precharge verification. Expected 0x%04h, got 0x%04h",
                       bank, TEST_DATA_0, verify_data);
            end
            // Wait for auto-precharge to complete
            wait_cycles(T_RP + 3);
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
            write_data(bank_idx[1:0], col_addr, TEST_DATA_0);

            // Precharge bank to start from known state
            precharge_bank(bank_idx[1:0]);

            // Activate again
            activate_bank(bank_idx[1:0], row_addr);

            // Issue read with auto-precharge
            read_auto_precharge(bank_idx[1:0], col_addr, read_data);

            // Check read data
            if (read_data !== TEST_DATA_0) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d read data mismatch. Expected 0x%04h, got 0x%04h",
                       bank_idx, TEST_DATA_0, read_data);
            end

            // Wait for auto-precharge to complete
            wait_cycles(T_RP + 3);

            // Scenario: read_auto_precharge_pending_bankX
            // Verify bank is precharged by activating it again
            verify_bank_precharged(bank_idx[1:0]);

            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Bank %0d auto-precharge read test passed", bank_idx);
        end

        // Additional corner case: back-to-back auto-precharge reads on different banks
        $display("INFO: [REQ_AUTO_PRECHARGE_READ] Testing back-to-back auto-precharge reads");

        // Activate Bank 0
        activate_bank(2'b00, 12'h200);
        write_data(2'b00, 12'h000, TEST_DATA_1);

        // Activate Bank 1
        activate_bank(2'b01, 12'h300);
        write_data(2'b01, 12'h000, TEST_DATA_2);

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
        wait_cycles(T_RP + 3);

        // Verify both banks are precharged
        verify_bank_precharged(2'b00);
        verify_bank_precharged(2'b01);

        // Corner case: auto-precharge read with data mask
        $display("INFO: [REQ_AUTO_PRECHARGE_READ] Testing auto-precharge read with data mask");

        activate_bank(2'b10, 12'h400);
        write_data(2'b10, 12'h000, TEST_DATA_3);

        // Read with DQM high during read (masks output)
        @(posedge Clk);
        Dq_oe = 1'b0;
        send_cmd(CMD_READ, 2'b10, {1'b0, 1'b1, 9'h000}, 2'b11);
        @(posedge Clk);
        send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);
        @(posedge Clk);
        // With DQM high, output may be masked; we just verify precharge occurs
        send_cmd(CMD_NOP, 2'b00, 12'h000, 2'b00);

        // Wait for auto-precharge to complete
        wait_cycles(T_RP + 3);

        // Verify bank is precharged
        verify_bank_precharged(2'b10);

        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        $finish;
    end

endmodule
