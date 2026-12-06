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

    // Clock generation: 10ns period (100MHz)
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP       = 4'b0111; // Cs_n=0, Ras_n=1, Cas_n=1, We_n=1
    localparam CMD_ACTIVATE  = 4'b0011; // Cs_n=0, Ras_n=0, Cas_n=1, We_n=1
    localparam CMD_PRECHARGE = 4'b0010; // Cs_n=0, Ras_n=0, Cas_n=1, We_n=0
    localparam CMD_READ      = 4'b0101; // Cs_n=0, Ras_n=1, Cas_n=0, We_n=1
    localparam CMD_WRITE     = 4'b0100; // Cs_n=0, Ras_n=1, Cas_n=0, We_n=0
    localparam CMD_LMR       = 4'b0000; // Cs_n=0, Ras_n=0, Cas_n=0, We_n=0
    localparam CMD_REFRESH   = 4'b0001; // Cs_n=0, Ras_n=0, Cas_n=0, We_n=1

    // Timing parameters in clock cycles (10ns period)
    localparam T_RP  = 2;  // 20ns
    localparam T_RCD = 2;  // 20ns
    localparam T_RAS = 5;  // 44ns -> 5 cycles minimum
    localparam T_WR  = 3;  // 15ns -> 2 cycles minimum, use 3 for safety margin
    localparam T_MRD = 2;  // 2 cycles
    localparam T_RRD = 2;  // 15ns -> 2 cycles
    localparam T_RC  = 7;  // 66ns -> 7 cycles

    // Write data driver
    reg [DATA_BITS-1:0] write_data;
    reg                 driving_dq;
    assign Dq = driving_dq ? write_data : {DATA_BITS{1'bz}};

    // Task to drive command on negedge to avoid races
    task drive_command(input [3:0] cmd, input [1:0] bank, input [ADDR_BITS-1:0] addr);
        @(negedge Clk);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Ba   = bank;
        Addr = addr;
        driving_dq = 1'b0;
    endtask

    // Task to wait for N clock cycles (posedge-based)
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
        end
    endtask

    // Task to issue NOP for specified cycles
    task nop_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            drive_command(CMD_NOP, 2'b00, 12'h000);
            wait_cycles(1);
        end
    endtask

    // Task to precharge a specific bank
    task precharge_bank(input [1:0] bank);
        // Precharge specific bank (A10=0)
        drive_command(CMD_PRECHARGE, bank, {1'b0, 11'h000});
        wait_cycles(1);
        // Wait tRP
        nop_cycles(T_RP);
    endtask

    // Task to precharge all banks
    task precharge_all();
        // Precharge all banks (A10=1)
        drive_command(CMD_PRECHARGE, 2'b00, {1'b1, 11'h000});
        wait_cycles(1);
        // Wait tRP
        nop_cycles(T_RP);
    endtask

    // Task to activate a bank with a row address
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        drive_command(CMD_ACTIVATE, bank, row_addr);
        wait_cycles(1);
        // Wait tRCD before read/write
        nop_cycles(T_RCD - 1);
    endtask

    // Task to write data to a column
    task write_column(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] addr_bits;
        addr_bits = {1'b0, col}; // A10=0 for no auto-precharge
        drive_command(CMD_WRITE, bank, addr_bits);
        driving_dq = 1'b1;
        write_data = data;
        wait_cycles(1);
        driving_dq = 1'b0;
        // Wait tWR before precharge
        nop_cycles(T_WR);
    endtask

    // Task to read data from a column
    task read_column(input [1:0] bank, input [COL_BITS-1:0] col, output [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] addr_bits;
        addr_bits = {1'b0, col}; // A10=0 for no auto-precharge
        drive_command(CMD_READ, bank, addr_bits);
        // CAS latency = 2: data appears 2 cycles after READ command
        // Cycle 0: READ command issued (negedge)
        // Cycle 1: first posedge after command
        // Cycle 2: second posedge after command - data is driven
        wait_cycles(2);
        // Sample data at the end of cycle 2 (just before next negedge)
        @(negedge Clk);
        data = Dq;
        // Wait one more cycle to complete read burst
        wait_cycles(1);
    endtask

    // Task to set mode register (CAS=2, burst length=1)
    task set_mode_register();
        // Mode register: CAS latency=2 (A6=1, A5=0, A4=0), burst length=1 (A2=0, A1=0, A0=0)
        // A12:A7=0, A6=1, A5:A3=0, A2:A0=0
        drive_command(CMD_LMR, 2'b00, {5'h00, 1'b1, 3'b000, 3'b000});
        wait_cycles(1);
        // Wait tMRD
        nop_cycles(T_MRD);
    endtask

    // Task to issue auto-refresh
    task auto_refresh();
        drive_command(CMD_REFRESH, 2'b00, 12'h000);
        wait_cycles(1);
        // Wait tRC
        nop_cycles(T_RC);
    endtask

    // Task to initialize DUT completely
    task initialize_dut();
        integer i;
        // Power-up: start with NOP, Cke high
        Cke = 1;
        Dqm = 2'b00;
        driving_dq = 1'b0;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        Ba = 2'b00;
        Addr = 12'h000;

        // Wait for clock stabilization
        wait_cycles(10);

        // Issue NOPs with Cke high to allow DUT to stabilize
        nop_cycles(5);

        // Precharge all banks (this should bring all banks to precharged state)
        precharge_all();

        // Issue two auto-refresh cycles
        auto_refresh();
        auto_refresh();

        // Precharge all banks again (required before LMR)
        precharge_all();

        // Load mode register
        set_mode_register();
    endtask

    // Task to test activation from precharged state
    task test_activate_precharged(
        input [1:0] bank,
        input [ADDR_BITS-1:0] row1,
        input [COL_BITS-1:0] col,
        input [DATA_BITS-1:0] data
    );
        reg [DATA_BITS-1:0] rd;
        reg [ADDR_BITS-1:0] row2;

        row2 = row1 + 12'h100;

        // Ensure bank is precharged
        precharge_bank(bank);

        // Activate with row1
        activate_bank(bank, row1);

        // Write data to col
        write_column(bank, col, data);

        // Wait tRAS before precharge (need at least T_RAS cycles from activate)
        // We already waited T_RCD-1 in activate, plus 1 for write command, plus T_WR
        // Total so far: (T_RCD-1) +1 + T_WR = T_RCD + T_WR
        // Need T_RAS total, so wait T_RAS - T_RCD - T_WR
        if (T_RAS > T_RCD + T_WR) begin
            nop_cycles(T_RAS - T_RCD - T_WR);
        end

        // Precharge bank
        precharge_bank(bank);

        // Activate with different row (row2)
        activate_bank(bank, row2);

        // Read from same col - should not match original data
        read_column(bank, col, rd);
        if (rd === data) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activation did not latch row address correctly (read matched after different row activate, expected mismatch)", bank);
        end

        // Wait tRAS before precharge
        nop_cycles(T_RAS - T_RCD);

        // Precharge bank
        precharge_bank(bank);

        // Activate with original row1
        activate_bank(bank, row1);

        // Read from col - should match original data
        read_column(bank, col, rd);
        if (rd !== data) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activation did not restore original row data (expected %h, got %h)", bank, data, rd);
        end

        // Wait tRAS before precharge
        nop_cycles(T_RAS - T_RCD);

        // Precharge bank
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

        // Ensure bank is precharged
        precharge_bank(bank);

        // Activate with row1
        activate_bank(bank, row1);

        // Activate again with row2 while bank is already active
        // According to spec: "Activation is only valid when the target bank is precharged"
        // This second activate should be ignored
        drive_command(CMD_ACTIVATE, bank, row2);
        wait_cycles(1);
        nop_cycles(1);

        // Write data to col - should go to row1 if second activate was ignored
        write_column(bank, col, data);

        // Wait tRAS before precharge
        if (T_RAS > T_RCD + T_WR + 2) begin
            nop_cycles(T_RAS - T_RCD - T_WR - 2);
        end

        // Precharge bank
        precharge_bank(bank);

        // Activate with row1
        activate_bank(bank, row1);

        // Read from col - should match if row1 was active during write
        read_column(bank, col, rd);
        if (rd !== data) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activate while active changed row (expected %h from row1, got %h)", bank, data, rd);
        end

        // Wait tRAS before precharge
        nop_cycles(T_RAS - T_RCD);

        // Precharge bank
        precharge_bank(bank);

        // Activate with row2
        activate_bank(bank, row2);

        // Read from col - should not match if data was written to row1
        read_column(bank, col, rd);
        if (rd === data) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d activate while active incorrectly latched new row (data found in row2)", bank);
        end

        // Wait tRAS before precharge
        nop_cycles(T_RAS - T_RCD);

        // Precharge bank
        precharge_bank(bank);
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Cke = 1;
        Dqm = 2'b00;
        write_data = 16'h0000;
        driving_dq = 1'b0;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        Ba = 2'b00;
        Addr = 12'h000;

        // Wait for clock to start
        wait_cycles(5);

        // Initialize DUT
        initialize_dut();

        $display("Starting REQ_BANK_ACTIVATE tests...");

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

endmodule
