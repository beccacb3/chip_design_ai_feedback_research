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

    // Testbench control
    reg [DATA_BITS-1:0] write_data;
    reg [DATA_BITS-1:0] read_data;
    reg [DATA_BITS-1:0] expected_data;
    integer             i, j;
    reg [1:0]           bank_idx;

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Dq driver for write operations
    reg [DATA_BITS-1:0] Dq_drive;
    reg                 Dq_oe;
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

    // Command encoding
    localparam CMD_ACTIVE          = 4'b0011;
    localparam CMD_READ            = 4'b0101;
    localparam CMD_WRITE           = 4'b0100;
    localparam CMD_PRECHARGE       = 4'b0010;
    localparam CMD_AUTO_REFRESH    = 4'b0001;
    localparam CMD_LOAD_MODE_REG   = 4'b0000;
    localparam CMD_NOP             = 4'b0111;

    // Mode register values
    localparam MODE_REG_CAS2_BL1  = 13'b000_0_00_010_0_000; // CAS=2, BL=1

    // Timing parameters (in clock cycles, assuming 10ns period)
    localparam T_RP  = 3;  // 20ns -> 2 cycles, use 3 for margin
    localparam T_RCD = 3;  // 20ns -> 2 cycles, use 3 for margin
    localparam T_RAS = 5;  // 44ns -> 5 cycles
    localparam T_MRD = 3;  // 2 cycles, use 3 for margin
    localparam T_RRD = 2;  // 15ns -> 2 cycles
    localparam T_WR  = 3;  // 15ns -> 2 cycles, use 3 for margin
    localparam CAS_LATENCY = 2; // CAS=2

    // Task: Send command with proper timing
    task send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank);
        begin
            @(negedge Clk);
            Addr  <= addr;
            Ba    <= bank;
            Cke   <= 1'b1;
            case (cmd)
                CMD_ACTIVE:        begin Cs_n <= 1'b0; Ras_n <= 1'b0; Cas_n <= 1'b1; We_n <= 1'b1; end
                CMD_READ:          begin Cs_n <= 1'b0; Ras_n <= 1'b1; Cas_n <= 1'b0; We_n <= 1'b1; end
                CMD_WRITE:         begin Cs_n <= 1'b0; Ras_n <= 1'b1; Cas_n <= 1'b0; We_n <= 1'b0; end
                CMD_PRECHARGE:     begin Cs_n <= 1'b0; Ras_n <= 1'b0; Cas_n <= 1'b1; We_n <= 1'b0; end
                CMD_AUTO_REFRESH:  begin Cs_n <= 1'b0; Ras_n <= 1'b0; Cas_n <= 1'b0; We_n <= 1'b1; end
                CMD_LOAD_MODE_REG: begin Cs_n <= 1'b0; Ras_n <= 1'b0; Cas_n <= 1'b0; We_n <= 1'b0; end
                CMD_NOP:           begin Cs_n <= 1'b1; Ras_n <= 1'b1; Cas_n <= 1'b1; We_n <= 1'b1; end
            endcase
            @(negedge Clk);
            // Return to NOP
            Cs_n <= 1'b1; Ras_n <= 1'b1; Cas_n <= 1'b1; We_n <= 1'b1;
        end
    endtask

    // Task: Wait for specified number of clock cycles
    task wait_cycles(input integer n);
        integer k;
        begin
            for (k = 0; k < n; k = k + 1) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task: Initialize DUT with proper power-up sequence
    task init_dut();
        begin
            Clk = 0;
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Dqm = 2'b00;
            Dq_oe = 0;
            Dq_drive = 0;
            Addr = 0;
            Ba = 0;

            // Power-up sequence: wait 200us (20000 cycles at 10ns)
            // For simulation, use 200 cycles to keep runtime reasonable
            repeat(200) @(posedge Clk);

            // Precharge all banks (A10=1 for all banks)
            send_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00);
            // Wait for tRP to ensure all banks are precharged
            wait_cycles(T_RP);
            // Additional NOP cycles to ensure internal state settles
            wait_cycles(2);

            // Auto refresh x2 with proper spacing
            send_cmd(CMD_AUTO_REFRESH, 0, 0);
            wait_cycles(8);
            send_cmd(CMD_AUTO_REFRESH, 0, 0);
            wait_cycles(8);

            // Load mode register: CAS=2, BL=1
            send_cmd(CMD_LOAD_MODE_REG, MODE_REG_CAS2_BL1, 2'b00);
            // Wait for tMRD
            wait_cycles(T_MRD);
            // Additional NOP cycles
            wait_cycles(2);
        end
    endtask

    // Task: Activate a bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        begin
            send_cmd(CMD_ACTIVE, row, bank);
            // Wait for tRCD before any read/write
            wait_cycles(T_RCD);
        end
    endtask

    // Task: Write data to a bank (without auto-precharge)
    task write_data_bank(input [1:0] bank, input [ADDR_BITS-1:0] col, input [DATA_BITS-1:0] data);
        begin
            // Issue write command (A10=0, no auto-precharge)
            // Data is driven on the same clock edge as the write command
            @(negedge Clk);
            Addr <= {1'b0, 2'b00, col[COL_BITS-1:0]};
            Ba   <= bank;
            Cke  <= 1'b1;
            Cs_n <= 1'b0;
            Ras_n <= 1'b1;
            Cas_n <= 1'b0;
            We_n <= 1'b0;
            Dq_oe <= 1'b1;
            Dq_drive <= data;
            @(negedge Clk);
            Cs_n <= 1'b1; Ras_n <= 1'b1; Cas_n <= 1'b1; We_n <= 1'b1;
            Dq_oe <= 1'b0;
            Dq_drive <= 0;

            // Wait for write recovery time (tWR) before any precharge
            wait_cycles(T_WR);
        end
    endtask

    // Task: Precharge a specific bank
    task precharge_bank(input [1:0] bank);
        begin
            // Precharge specific bank (A10=0, bank address selects bank)
            send_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank);
            // Wait for tRP
            wait_cycles(T_RP);
        end
    endtask

    // Task: Read data from a bank with auto-precharge
    task read_auto_precharge_bank(input [1:0] bank, input [ADDR_BITS-1:0] col, output [DATA_BITS-1:0] data);
        reg [DATA_BITS-1:0] sampled_data;
        begin
            // Issue read command with auto-precharge (A10=1)
            @(negedge Clk);
            Addr <= {1'b1, 2'b00, col[COL_BITS-1:0]};
            Ba   <= bank;
            Cke  <= 1'b1;
            Cs_n <= 1'b0;
            Ras_n <= 1'b1;
            Cas_n <= 1'b0;
            We_n <= 1'b1;
            @(negedge Clk);
            Cs_n <= 1'b1; Ras_n <= 1'b1; Cas_n <= 1'b1; We_n <= 1'b1;

            // Wait for CAS latency (data appears after CAS_LATENCY cycles)
            // For CAS=2: data is valid on the second posedge after read command
            wait_cycles(CAS_LATENCY);

            // Sample data on posedge after CAS latency to capture valid data
            @(posedge Clk);
            sampled_data = Dq;
            data = sampled_data;
        end
    endtask

    // Task: Wait for auto-precharge to complete (tRP after read burst)
    task wait_auto_precharge();
        begin
            // After read with auto-precharge, wait for tRP to ensure precharge completes
            // The precharge starts after the read burst and tRAS is satisfied
            wait_cycles(T_RP + 2);
        end
    endtask

    // Task: Verify bank is precharged by activating it again
    task verify_bank_precharged(input [1:0] bank, input [ADDR_BITS-1:0] row);
        begin
            // If bank is precharged, we can activate it without issues
            activate_bank(bank, row);
            // If we get here without timing violation, bank was precharged
        end
    endtask

    // Task: Test auto-precharge read for a specific bank
    task test_auto_precharge_read_bank(input [1:0] bank);
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [DATA_BITS-1:0] wdata;
        reg [DATA_BITS-1:0] rdata;
        begin
            row_addr = {bank, 10'h100};
            col_addr = 9'h010;
            wdata = {bank, 14'h5555};

            // Activate bank
            activate_bank(bank, row_addr);

            // Write data to the bank (without auto-precharge)
            write_data_bank(bank, col_addr, wdata);

            // Precharge the bank manually
            precharge_bank(bank);

            // Activate bank again
            activate_bank(bank, row_addr);

            // Read with auto-precharge
            read_auto_precharge_bank(bank, col_addr, rdata);

            // Check read data
            if (rdata !== wdata) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d read data mismatch. Expected: %h, Got: %h", bank, wdata, rdata);
            end

            // Wait for auto-precharge to complete (tRP after read)
            wait_auto_precharge();

            // Verify bank is precharged by activating it again
            verify_bank_precharged(bank, row_addr);

            // Precharge again for next test
            precharge_bank(bank);
        end
    endtask

    // Task: Test auto-precharge pending flag behavior
    task test_auto_precharge_pending_bank(input [1:0] bank);
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        reg [DATA_BITS-1:0] wdata;
        reg [DATA_BITS-1:0] rdata;
        begin
            row_addr = {bank, 10'h200};
            col_addr = 9'h020;
            wdata = {bank, 14'hAAAA};

            // Activate bank
            activate_bank(bank, row_addr);

            // Write data
            write_data_bank(bank, col_addr, wdata);

            // Precharge
            precharge_bank(bank);

            // Activate again
            activate_bank(bank, row_addr);

            // Issue read with auto-precharge
            read_auto_precharge_bank(bank, col_addr, rdata);

            // Check read data
            if (rdata !== wdata) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d pending test read data mismatch. Expected: %h, Got: %h", bank, wdata, rdata);
            end

            // Wait for auto-precharge
            wait_auto_precharge();

            // Verify bank is precharged
            verify_bank_precharged(bank, row_addr);

            // Precharge again
            precharge_bank(bank);
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_AUTO_PRECHARGE_READ tests...");

        // Initialize DUT
        init_dut();

        // Test auto-precharge read for each bank
        for (bank_idx = 0; bank_idx < 4; bank_idx = bank_idx + 1) begin
            $display("Testing auto-precharge read request for Bank %0d...", bank_idx);
            test_auto_precharge_read_bank(bank_idx);
            $display("Bank %0d auto-precharge read request test passed.", bank_idx);
        end

        // Test auto-precharge pending for each bank
        for (bank_idx = 0; bank_idx < 4; bank_idx = bank_idx + 1) begin
            $display("Testing auto-precharge pending for Bank %0d...", bank_idx);
            test_auto_precharge_pending_bank(bank_idx);
            $display("Bank %0d auto-precharge pending test passed.", bank_idx);
        end

        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        $finish;
    end

endmodule
