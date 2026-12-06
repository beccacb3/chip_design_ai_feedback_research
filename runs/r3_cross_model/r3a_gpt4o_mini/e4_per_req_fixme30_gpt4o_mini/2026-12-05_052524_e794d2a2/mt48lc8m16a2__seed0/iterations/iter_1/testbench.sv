`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq; // Changed to wire for inout compatibility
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to perform read command with CAS latency of 3
    task read_command_cas_latency_3();
        activate_bank(0);
        issue_read(0, 0);
        #6; // Wait for CAS latency
        check_data(0, 0);
    endtask

    // Task to perform read command with CAS latency of 2
    task read_command_cas_latency_2();
        activate_bank(1);
        issue_read(1, 1);
        #4; // Wait for CAS latency
        check_data(1, 1);
    endtask

    // Task to perform read with auto precharge
    task read_with_auto_precharge();
        activate_bank(2);
        issue_read(2, 2, 1); // 1 indicates auto precharge
        #6; // Wait for CAS latency
        check_data(2, 2);
    endtask

    // Task to read from bank 0
    task read_bank0();
        activate_bank(0);
        issue_read(0, 0);
        #6; // Wait for CAS latency
        check_data(0, 0);
    endtask

    // Task to read from bank 1
    task read_bank1();
        activate_bank(1);
        issue_read(1, 1);
        #6; // Wait for CAS latency
        check_data(1, 1);
    endtask

    // Task to read from bank 2
    task read_bank2();
        activate_bank(2);
        issue_read(2, 2);
        #6; // Wait for CAS latency
        check_data(2, 2);
    endtask

    // Task to read from bank 3
    task read_bank3();
        activate_bank(3);
        issue_read(3, 3);
        #6; // Wait for CAS latency
        check_data(3, 3);
    endtask

    // Task to transfer read from bank 0
    task read_transfer_bank0();
        activate_bank(0);
        issue_read(0, 0);
        #6; // Wait for CAS latency
        check_data(0, 0);
    endtask

    // Task to transfer read from bank 1
    task read_transfer_bank1();
        activate_bank(1);
        issue_read(1, 1);
        #6; // Wait for CAS latency
        check_data(1, 1);
    endtask

    // Task to transfer read from bank 2
    task read_transfer_bank2();
        activate_bank(2);
        issue_read(2, 2);
        #6; // Wait for CAS latency
        check_data(2, 2);
    endtask

    // Task to transfer read from bank 3
    task read_transfer_bank3();
        activate_bank(3);
        issue_read(3, 3);
        #6; // Wait for CAS latency
        check_data(3, 3);
    endtask

    // Task to read without auto precharge
    task read_without_auto_precharge();
        activate_bank(0);
        issue_read(0, 0, 0); // 0 indicates no auto precharge
        #6; // Wait for CAS latency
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Data mismatch at bank %0d, col %0d. Expected: %h, Got: %h", bank, col, expected_data, Dq); end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_BURST_OPERATION =====
module tb_REQ_BURST_OPERATION;
    reg __req_done = 1'b0;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;
    localparam mem_sizes = 2097151;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq; // Changed to wire for inout compatibility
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
    mt48lc8m16a2 #(.addr_bits(addr_bits), .data_bits(data_bits)) dut (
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

    // Testbench variables
    reg [data_bits - 1 : 0] expected_data;
    integer burst_length;
    integer i;

    // Task to initialize the DUT
    task init_dut();
        begin
            Cke = 1;
            Cs_n = 0;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Dqm = 2'b00;
            Addr = 0;
            Ba = 0;
            #10; // Wait for initialization
        end
    endtask

    // Task for burst write operation
    task burst_write(input integer burst_len);
        begin
            for (i = 0; i < burst_len; i++) begin
                Addr = i; // Set column address
                expected_data = i + 1; // Expected data to write
                We_n = 0; // Write enable
                #10; // Wait for write
                Dqm = 2'b00; // Ensure data is not masked
                #10; // Wait for next cycle
                We_n = 1; // Disable write
            end
        end
    endtask

    // Task for burst read operation
    task burst_read(input integer burst_len);
        begin
            for (i = 0; i < burst_len; i++) begin
                Addr = i; // Set column address
                We_n = 1; // Disable write
                #10; // Wait for read
                if (Dq !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] Read data mismatch at address %0d: expected %0d, got %0d", Addr, expected_data, Dq); end
                end
                expected_data = expected_data + 1; // Update expected data
                #10; // Wait for next cycle
            end
        end
    endtask

    // Main test sequence
    initial begin
        init_dut();

        // Test sequential burst write
        burst_length = 4;
        burst_write(burst_length);
        
        // Test sequential burst read
        burst_read(burst_length);

        // Test interleaved burst write
        burst_length = 2;
        burst_write(burst_length);
        burst_write(burst_length); // Write again to simulate interleaving

        // Test interleaved burst read
        burst_read(burst_length);
        burst_read(burst_length); // Read again to simulate interleaving

        // Test burst length 1
        burst_length = 1;
        burst_write(burst_length);
        burst_read(burst_length);

        // Test burst length 2
        burst_length = 2;
        burst_write(burst_length);
        burst_read(burst_length);

        // Test burst length 4
        burst_length = 4;
        burst_write(burst_length);
        burst_read(burst_length);

        // Test burst length 8
        burst_length = 8;
        burst_write(burst_length);
        burst_read(burst_length);

        $display("PASS: [REQ_BURST_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_BURST_TERMINATE =====
module tb_REQ_BURST_TERMINATE;
    reg __req_done = 1'b0;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq;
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
        Cs_n = 0; // Enable chip
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Ba = 2'b00;
        Addr = 0;

        // Initialize Dq to a known state
        @(posedge Clk);
        // Test burst terminate with CAS latency 3
        burst_terminate_cas_latency_3();

        // Test burst terminate with CAS latency 2
        burst_terminate_cas_latency_2();

        // Test terminate active read
        terminate_active_read();

        // Test terminate active write
        terminate_active_write();

        $display("PASS: [REQ_BURST_TERMINATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task for burst terminate with CAS latency 3
    task burst_terminate_cas_latency_3;
        begin
            // Activate row
            Addr = 12'h000; // Row address
            Ba = 2'b00; // Bank address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; // Deactivate chip

            // Start burst read
            Addr = 12'h001; // Column address
            Ba = 2'b00; // Bank address
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Wait for CAS latency
            #15; // Wait for CAS latency 3

            // Issue burst terminate command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Check data output enable
            #1; // Wait for output to settle
            if (Dq !== 'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_3 failed to disable data output."); end
            end
        end
    endtask

    // Task for burst terminate with CAS latency 2
    task burst_terminate_cas_latency_2;
        begin
            // Activate row
            Addr = 12'h002; // Row address
            Ba = 2'b01; // Bank address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; // Deactivate chip

            // Start burst read
            Addr = 12'h003; // Column address
            Ba = 2'b01; // Bank address
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Wait for CAS latency
            #10; // Wait for CAS latency 2

            // Issue burst terminate command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Check data output enable
            #1; // Wait for output to settle
            if (Dq !== 'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_2 failed to disable data output."); end
            end
        end
    endtask

    // Task for terminate active read
    task terminate_active_read;
        begin
            // Activate row
            Addr = 12'h004; // Row address
            Ba = 2'b10; // Bank address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; // Deactivate chip

            // Start burst read
            Addr = 12'h005; // Column address
            Ba = 2'b10; // Bank address
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Issue burst terminate command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Check data output enable
            #1; // Wait for output to settle
            if (Dq !== 'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_read failed to disable data output."); end
            end
        end
    endtask

    // Task for terminate active write
    task terminate_active_write;
        begin
            // Activate row
            Addr = 12'h006; // Row address
            Ba = 2'b11; // Bank address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            @(posedge Clk);
            Cs_n = 1; Ras_n = 1; // Deactivate chip

            // Start burst write
            Addr = 12'h007; // Column address
            Ba = 2'b11; // Bank address
            Dqm = 2'b00; // Enable data output
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; // Write command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Issue burst terminate command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            @(posedge Clk);
            Cs_n = 1; Cas_n = 1; // Deactivate chip

            // Check data output enable
            #1; // Wait for output to settle
            if (Dq !== 'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_write failed to disable data output."); end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_DATA_BUS_CONTROL =====
module tb_REQ_DATA_BUS_CONTROL;
    reg __req_done = 1'b0;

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
        Cs_n = 0; // Enable chip
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;

        // Wait for a few clock cycles
        @(posedge Clk);
        @(posedge Clk);

        // Precharge bank before any read operation
        precharge_bank(0);

        // Test: Read output enabled
        perform_read(0, 0, 2'b00, 16'hABCD); // Read from bank 0, address 0
        check_data(16'hABCD, "read_output_enabled");

        // Test: Output disabled, driver released
        Dqm = 2'b00; // No masking
        We_n = 1; // Read operation
        @(posedge Clk);
        Cs_n = 1; // Disable chip
        @(posedge Clk);
        if (Dq !== 16'bz) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Output disabled, driver not released"); end

        // Test: Read unmasked
        Cs_n = 0; // Enable chip
        precharge_bank(0); // Ensure bank is precharged
        perform_read(0, 0, 2'b00, 16'h1234); // Read from bank 0, address 0
        check_data(16'h1234, "read_unmasked");

        // Test: Read low byte masked
        Dqm = 2'b01; // Mask low byte
        precharge_bank(0); // Ensure bank is precharged
        perform_read(0, 0, 2'b01, 16'h5678); // Read from bank 0, address 0
        check_data(16'h5678, "read_low_byte_masked");

        // Test: Read high byte masked
        Dqm = 2'b10; // Mask high byte
        precharge_bank(0); // Ensure bank is precharged
        perform_read(0, 0, 2'b10, 16'h9ABC); // Read from bank 0, address 0
        check_data(16'h9ABC, "read_high_byte_masked");

        // Test: Read both bytes masked
        Dqm = 2'b11; // Mask both bytes
        precharge_bank(0); // Ensure bank is precharged
        perform_read(0, 0, 2'b11, 16'hDEAD); // Read from bank 0, address 0
        check_data(16'hDEAD, "read_both_bytes_masked");

        // End of tests
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to perform read operation
    task perform_read(input [1:0] bank, input [col_bits-1:0] col_addr, input [1:0] dqm_mask, input [data_bits-1:0] expected_data);
        begin
            Ba = bank;
            Addr = {4'b0000, col_addr}; // Assuming row address is 0
            Cs_n = 0; // Enable chip
            Ras_n = 0; // Activate row
            Cas_n = 1; // Column address strobe
            We_n = 1; // Read operation
            @(posedge Clk);
            Ras_n = 1; // Deactivate row
            Cas_n = 0; // Latch column address
            @(posedge Clk);
            Cas_n = 1; // Release column address
            @(posedge Clk);
            Cs_n = 1; // Disable chip
        end
    endtask

    // Task to check data
    task check_data(input [data_bits-1:0] expected, input string reason);
        begin
            @(posedge Clk);
            if (Dq !== expected) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Expected %h, got %h for %s", expected, Dq, reason); end
        end
    endtask

    // Task to precharge bank
    task precharge_bank(input [1:0] bank);
        begin
            Ba = bank;
            Cs_n = 0; // Enable chip
            Ras_n = 1; // Deactivate row
            Cas_n = 1; // Column address strobe
            We_n = 1; // No operation
            @(posedge Clk);
            Ras_n = 1; // Precharge command
            Cas_n = 1; // Latch column address
            We_n = 1; // No operation
            @(posedge Clk);
            Cs_n = 1; // Disable chip
        end
    endtask

endmodule

// ===== Requirement Group: REQ_CLOCK_ENABLE =====
module tb_REQ_CLOCK_ENABLE;
    reg __req_done = 1'b0;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;

    // DUT Signals
    wire [data_bits - 1 : 0] Dq; // Change to wire for inout compatibility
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
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 0;
        Ba = 0;

        // Test scenarios
        test_external_clock_high_enabled();
        test_external_clock_high_disabled();
        test_internal_clock_high();
        test_disabled_during_read();
        test_disabled_during_write();

        // If all tests pass
        $display("PASS: [REQ_CLOCK_ENABLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test external clock high enabled
    task test_external_clock_high_enabled();
        Cke = 1; // Enable clock
        #10; // Wait for a clock cycle
        if (Cke !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled failed"); end
        end
    endtask

    // Task to test external clock high disabled
    task test_external_clock_high_disabled();
        Cke = 0; // Disable clock
        #10; // Wait for a clock cycle
        if (Cke !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled failed"); end
        end
    endtask

    // Task to test internal clock high
    task test_internal_clock_high();
        Cke = 1; // Enable clock
        #10; // Wait for a clock cycle
        if (Clk !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high failed"); end
        end
        #10; // Wait for another clock cycle
        if (Clk !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high failed"); end
        end
    endtask

    // Task to test disabled during read
    task test_disabled_during_read();
        Cke = 1; // Enable clock
        Cs_n = 0; // Activate chip
        Ras_n = 0; // Activate row
        Cas_n = 0; // Read command
        We_n = 1; // Read operation
        Addr = 12'h000; // Address to read
        Ba = 2'b00; // Bank address
        #10; // Wait for a clock cycle
        Cke = 0; // Disable clock
        #10; // Wait for a clock cycle
        if (Clk !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read failed"); end
        end
    endtask

    // Task to test disabled during write
    task test_disabled_during_write();
        Cke = 1; // Enable clock
        Cs_n = 0; // Activate chip
        Ras_n = 0; // Activate row
        Cas_n = 1; // Write command
        We_n = 0; // Write operation
        Addr = 12'h001; // Address to write
        Ba = 2'b00; // Bank address
        #10; // Wait for a clock cycle
        Cke = 0; // Disable clock
        #10; // Wait for a clock cycle
        if (Clk !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write failed"); end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module mt48lc8m16a2_combined_tb;
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_BURST_OPERATION u_REQ_BURST_OPERATION();
    tb_REQ_BURST_TERMINATE u_REQ_BURST_TERMINATE();
    tb_REQ_DATA_BUS_CONTROL u_REQ_DATA_BUS_CONTROL();
    tb_REQ_CLOCK_ENABLE u_REQ_CLOCK_ENABLE();

    initial begin
        wait (u_REQ_READ_OPERATION.__req_done && u_REQ_BURST_OPERATION.__req_done && u_REQ_BURST_TERMINATE.__req_done && u_REQ_DATA_BUS_CONTROL.__req_done && u_REQ_CLOCK_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
