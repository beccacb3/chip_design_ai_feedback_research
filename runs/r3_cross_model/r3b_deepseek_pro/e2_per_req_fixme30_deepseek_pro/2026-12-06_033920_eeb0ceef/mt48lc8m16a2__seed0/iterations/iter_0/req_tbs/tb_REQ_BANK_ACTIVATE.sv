module tb_REQ_BANK_ACTIVATE;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // Testbench signals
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
        .col_bits (COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq   (Dq),
        .Addr (Addr),
        .Ba   (Ba),
        .Clk  (Clk),
        .Cke  (Cke),
        .Cs_n (Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n (We_n),
        .Dqm  (Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_ACTIVATE = 4'b0011; // Cs_n=0, Ras_n=0, Cas_n=1, We_n=1
    localparam CMD_PRECHARGE = 4'b0010; // Cs_n=0, Ras_n=0, Cas_n=1, We_n=0
    localparam CMD_NOP       = 4'b0111; // Cs_n=0, Ras_n=1, Cas_n=1, We_n=1

    // Task to drive command
    task drive_command(input [3:0] cmd, input [1:0] bank, input [ADDR_BITS-1:0] addr);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Ba   = bank;
        Addr = addr;
    endtask

    // Task to wait for N clock cycles
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
        end
    endtask

    // Task to initialize DUT to a known state
    task initialize_dut();
        // Power-up sequence: start with NOP, then precharge all banks
        Cke  = 1;
        Dqm  = 2'b00;
        Clk  = 0;
        drive_command(CMD_NOP, 2'b00, 12'h000);
        wait_cycles(5);

        // Precharge all banks (A10=1)
        drive_command(CMD_PRECHARGE, 2'b00, {1'b1, 11'h000});
        wait_cycles(2);

        // Two auto-refresh cycles (simplified: just NOPs to satisfy timing)
        drive_command(CMD_NOP, 2'b00, 12'h000);
        wait_cycles(10);
    endtask

    // Task to precharge a specific bank
    task precharge_bank(input [1:0] bank);
        // Precharge specific bank (A10=0)
        drive_command(CMD_PRECHARGE, bank, {1'b0, 11'h000});
        wait_cycles(2);
    endtask

    // Task to activate a bank with a row address
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        drive_command(CMD_ACTIVATE, bank, row_addr);
        wait_cycles(1);
    endtask

    // Task to check if a bank is active by attempting a read and checking DQ output
    // Since we cannot directly access internal state, we use functional behavior:
    // An active bank allows reads; a precharged bank does not drive DQ.
    // However, for this test, we rely on the specification: activating an already active bank
    // is invalid and should be ignored or cause no state change. We verify by checking
    // that subsequent operations behave as if the bank remained active with the original row.
    // For simplicity, we check that a second activate to the same bank does not cause
    // a functional error (like corruption) and that the bank remains active.
    // We'll use a read operation to verify row address latching indirectly.

    // Since internal signals are not accessible, we verify activation by:
    // 1. Activate bank with row X.
    // 2. Write data to column Y.
    // 3. Precharge bank.
    // 4. Activate bank with row Z (different row).
    // 5. Read from column Y. Data should be different (or default) because row Z is active.
    // This confirms row address latching.

    // For "activate already active" test:
    // 1. Activate bank with row X.
    // 2. Activate same bank with row Y (should be ignored or cause no change).
    // 3. Write data to column Z.
    // 4. Precharge.
    // 5. Activate with row X.
    // 6. Read column Z. If data matches write, then second activate was ignored (row X remained active).
    // If data does not match, then row Y became active.

    // We'll implement a helper to write and read data.
    // Note: Dq is inout; we need to drive it during writes and release during reads.
    reg [DATA_BITS-1:0] write_data;
    reg [DATA_BITS-1:0] read_data;
    reg                 read_valid;

    // Drive Dq during writes
    assign Dq = (Cs_n == 0 && Ras_n == 1 && Cas_n == 0 && We_n == 0) ? write_data : {DATA_BITS{1'bz}};

    // Task to write data to a column
    task write_column(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data);
        // Write command: Cs_n=0, Ras_n=1, Cas_n=0, We_n=0
        drive_command(4'b0100, bank, {1'b0, col}); // A10=0 for no auto-precharge
        write_data = data;
        wait_cycles(1);
        // After write, wait for tWR (simplified: 2 cycles)
        drive_command(CMD_NOP, bank, 12'h000);
        wait_cycles(2);
    endtask

    // Task to read data from a column
    task read_column(input [1:0] bank, input [COL_BITS-1:0] col, output [DATA_BITS-1:0] data);
        // Read command: Cs_n=0, Ras_n=1, Cas_n=0, We_n=1
        drive_command(4'b0101, bank, {1'b0, col}); // A10=0
        // CAS latency is 2 by default after mode register set? We'll assume default CAS=2.
        // Wait for CAS latency
        wait_cycles(2);
        // Sample Dq
        data = Dq;
        wait_cycles(1);
        drive_command(CMD_NOP, bank, 12'h000);
        wait_cycles(1);
    endtask

    // Task to set mode register (CAS=2, burst=1)
    task set_mode_register();
        // Load Mode Register command: Cs_n=0, Ras_n=0, Cas_n=0, We_n=0
        // Mode register value: CAS latency=2 (bits 6:4 = 010), burst length=1 (bits 2:0 = 000)
        // Address bits: BA1:0=00, A12:0 = mode value
        // For CAS=2: A6=1, A5=0, A4=0; burst=1: A2=0, A1=0, A0=0
        drive_command(4'b0000, 2'b00, {5'h00, 1'b1, 2'b00, 4'h0}); // A6=1
        wait_cycles(2); // tMRD
    endtask

    // Test variables
    integer test_num;
    reg [ADDR_BITS-1:0] row_addr;
    reg [COL_BITS-1:0]  col_addr;
    reg [DATA_BITS-1:0] wdata;
    reg [DATA_BITS-1:0] rdata;
    reg [DATA_BITS-1:0] expected_data;

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Cke = 1;
        Dqm = 2'b00;
        write_data = 16'h0000;
        drive_command(CMD_NOP, 2'b00, 12'h000);
        wait_cycles(10);

        initialize_dut();
        set_mode_register();

        $display("Starting REQ_BANK_ACTIVATE tests...");

        // Test scenarios
        // We'll test each bank: activate from precharged, then verify row latching.
        // Then test activating an already active bank.

        // Helper task to test activation of a bank
        // This task:
        // 1. Precharges the bank.
        // 2. Activates with row_addr1.
        // 3. Writes data to col_addr.
        // 4. Precharges.
        // 5. Activates with row_addr2 (different).
        // 6. Reads from col_addr. Expects data != wdata (since different row).
        // 7. Precharges.
        // 8. Activates with row_addr1 again.
        // 9. Reads from col_addr. Expects data == wdata.
        // This confirms that activation correctly latches row address.

        // Test activate_bank0_precharged
        $display("Test: activate_bank0_precharged");
        test_activate_precharged(2'b00, 12'h100, 9'h10, 16'hAAAA);

        // Test activate_bank1_precharged
        $display("Test: activate_bank1_precharged");
        test_activate_precharged(2'b01, 12'h200, 9'h20, 16'hBBBB);

        // Test activate_bank2_precharged
        $display("Test: activate_bank2_precharged");
        test_activate_precharged(2'b10, 12'h300, 9'h30, 16'hCCCC);

        // Test activate_bank3_precharged
        $display("Test: activate_bank3_precharged");
        test_activate_precharged(2'b11, 12'h400, 9'h40, 16'hDDDD);

        // Test activate_already_active for each bank
        $display("Test: activate_already_active_bank0");
        test_activate_already_active(2'b00, 12'h500, 12'h600, 9'h50, 16'h1234);

        $display("Test: activate_already_active_bank1");
        test_activate_already_active(2'b01, 12'h700, 12'h800, 9'h60, 16'h5678);

        $display("Test: activate_already_active_bank2");
        test_activate_already_active(2'b10, 12'h900, 12'hA00, 9'h70, 16'h9ABC);

        $display("Test: activate_already_active_bank3");
        test_activate_already_active(2'b11, 12'hB00, 12'hC00, 9'h80, 16'hDEF0);

        $display("PASS: [REQ_BANK_ACTIVATE]");
        $finish;
    end

    // Task to test activation from precharged state
    task test_activate_precharged(
        input [1:0] bank,
        input [ADDR_BITS-1:0] row1,
        input [COL_BITS-1:0] col,
        input [DATA_BITS-1:0] data
    );
        reg [DATA_BITS-1:0] rd;
        // Precharge bank
        precharge_bank(bank);
        // Activate with row1
        activate_bank(bank, row1);
        // Write data to col
        write_column(bank, col, data);
        // Precharge
        precharge_bank(bank);
        // Activate with different row (row1 + 1)
        activate_bank(bank, row1 + 1);
        // Read from same col
        read_column(bank, col, rd);
        // Data should not match (since different row)
        if (rd === data) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activation did not latch row address correctly (read matched after different row activate)", bank);
        end
        // Precharge
        precharge_bank(bank);
        // Activate with original row1
        activate_bank(bank, row1);
        // Read from col
        read_column(bank, col, rd);
        // Data should match
        if (rd !== data) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activation did not restore original row data (expected %h, got %h)", bank, data, rd);
        end
        // Precharge
        precharge_bank(bank);
    endtask

    // Task to test activating an already active bank
    task test_activate_already_active(
        input [1:0] bank,
        input [ADDR_BITS-1:0] row1,
        input [ADDR_BITS-1:0] row2,
        input [COL_BITS-1:0] col,
        input [DATA_BITS-1:0] data
    );
        reg [DATA_BITS-1:0] rd;
        // Precharge bank
        precharge_bank(bank);
        // Activate with row1
        activate_bank(bank, row1);
        // Activate again with row2 (should be ignored or cause no change)
        activate_bank(bank, row2);
        // Write data to col
        write_column(bank, col, data);
        // Precharge
        precharge_bank(bank);
        // Activate with row1
        activate_bank(bank, row1);
        // Read from col
        read_column(bank, col, rd);
        // If second activate was ignored, row1 was active during write, so data should match.
        // If second activate changed row to row2, data would be in row2, not row1.
        if (rd !== data) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activate while active changed row (expected %h, got %h)", bank, data, rd);
        end
        // Also verify that row2 does not have the data
        precharge_bank(bank);
        activate_bank(bank, row2);
        read_column(bank, col, rd);
        if (rd === data) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activate while active incorrectly latched new row (data found in row2)", bank);
        end
        // Precharge
        precharge_bank(bank);
    endtask

endmodule
