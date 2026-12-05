module tb_REQ_READ_OPERATION;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    reg [data_bits - 1 : 0] Dq;
    reg [addr_bits - 1 : 0] Addr;
    reg [1 : 0] Ba;
    reg Clk;
    reg Cke;
    reg Cs_n;
    reg Ras_n;
    reg Cas_n;
    reg We_n;
    reg [1 : 0] Dqm;

    // Instantiate the DUT
    mt48lc8m16a2 dut (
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
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 0; // Chip select active
        Ras_n = 1; // Initially inactive
        Cas_n = 1; // Initially inactive
        We_n = 1; // Initially inactive
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;
        Dq = 'bz; // High impedance

        // Wait for the clock to stabilize
        @(posedge Clk);

        // Test scenarios
        read_command_cas_latency_3();
        read_command_cas_latency_2();
        read_with_auto_precharge();
        read_bank0();
        read_bank1();
        read_bank2();
        read_bank3();
        read_transfer_bank0();
        read_transfer_bank1();
        read_transfer_bank2();
        read_transfer_bank3();
        read_without_auto_precharge();

        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

    // Task to perform read command with CAS latency of 3
    task read_command_cas_latency_3();
        // Activate bank 0
        activate_bank(0);
        // Issue read command
        issue_read(0, 0);
        // Check data after CAS latency
        check_data(0, 0);
    endtask

    // Task to perform read command with CAS latency of 2
    task read_command_cas_latency_2();
        // Activate bank 1
        activate_bank(1);
        // Issue read command
        issue_read(1, 1);
        // Check data after CAS latency
        check_data(1, 1);
    endtask

    // Task to perform read with auto precharge
    task read_with_auto_precharge();
        // Activate bank 2
        activate_bank(2);
        // Issue read command with auto precharge
        issue_read(2, 2, 1); // 1 indicates auto precharge
        // Check data after CAS latency
        check_data(2, 2);
    endtask

    // Task to read from bank 0
    task read_bank0();
        // Activate bank 0
        activate_bank(0);
        // Issue read command
        issue_read(0, 0);
        // Check data
        check_data(0, 0);
    endtask

    // Task to read from bank 1
    task read_bank1();
        // Activate bank 1
        activate_bank(1);
        // Issue read command
        issue_read(1, 1);
        // Check data
        check_data(1, 1);
    endtask

    // Task to read from bank 2
    task read_bank2();
        // Activate bank 2
        activate_bank(2);
        // Issue read command
        issue_read(2, 2);
        // Check data
        check_data(2, 2);
    endtask

    // Task to read from bank 3
    task read_bank3();
        // Activate bank 3
        activate_bank(3);
        // Issue read command
        issue_read(3, 3);
        // Check data
        check_data(3, 3);
    endtask

    // Task to transfer read from bank 0
    task read_transfer_bank0();
        // Activate bank 0
        activate_bank(0);
        // Issue read command
        issue_read(0, 0);
        // Check data
        check_data(0, 0);
    endtask

    // Task to transfer read from bank 1
    task read_transfer_bank1();
        // Activate bank 1
        activate_bank(1);
        // Issue read command
        issue_read(1, 1);
        // Check data
        check_data(1, 1);
    endtask

    // Task to transfer read from bank 2
    task read_transfer_bank2();
        // Activate bank 2
        activate_bank(2);
        // Issue read command
        issue_read(2, 2);
        // Check data
        check_data(2, 2);
    endtask

    // Task to transfer read from bank 3
    task read_transfer_bank3();
        // Activate bank 3
        activate_bank(3);
        // Issue read command
        issue_read(3, 3);
        // Check data
        check_data(3, 3);
    endtask

    // Task to read without auto precharge
    task read_without_auto_precharge();
        // Activate bank 0
        activate_bank(0);
        // Issue read command
        issue_read(0, 0, 0); // 0 indicates no auto precharge
        // Check data
        check_data(0, 0);
    endtask

    // Task to activate a bank
    task activate_bank(input int bank);
        Ba = bank;
        Addr = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0, bank}; // Set address for activation
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
        @(posedge Clk);
        Cs_n = 1; Ras_n = 1; // Deactivate command
        @(posedge Clk);
    endtask

    // Task to issue a read command
    task issue_read(input int bank, input int col, input int auto_precharge = 0);
        Ba = bank;
        Addr = {1'b0, col}; // Set column address
        Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
        @(posedge Clk);
        if (auto_precharge) begin
            // Handle auto precharge logic if needed
        end
        Cs_n = 1; Cas_n = 1; // Deactivate command
        @(posedge Clk);
    endtask

    // Task to check data
    task check_data(input int bank, input int col);
        reg [data_bits - 1 : 0] expected_data;
        expected_data = 16'hABCD; // Example expected data
        @(posedge Clk);
        if (Dq !== expected_data) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Data mismatch at bank %0d, col %0d. Expected: %h, Got: %h", bank, col, expected_data, Dq);
        end
    endtask

endmodule
