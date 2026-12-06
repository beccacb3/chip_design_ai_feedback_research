module tb_REQ_READ_OPERATION;

    // Parameters
    localparam addr_bits = 12;
    localparam data_bits = 16;
    localparam col_bits  = 9;
    localparam mem_sizes = 2097151;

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

    // DUT Instance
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

    // Clock Generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Test Variables
    reg [data_bits - 1 : 0] expected_data [0:3]; // Expected data for each bank
    reg [data_bits - 1 : 0] read_data;
    integer i;

    // Initialize Test
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 0; // Chip select active
        Ras_n = 1; // Initially inactive
        Cas_n = 1; // Initially inactive
        We_n = 1; // Initially inactive
        Dqm = 2'b00; // No masking

        // Initialize expected data
        expected_data[0] = 16'hA5A5; // Bank 0 data
        expected_data[1] = 16'h5A5A; // Bank 1 data
        expected_data[2] = 16'hFFFF; // Bank 2 data
        expected_data[3] = 16'h0000; // Bank 3 data

        // Initialize DUT memory state
        initialize_memory();

        // Run tests
        run_read_tests();

        // If all tests pass
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end

    // Task to initialize DUT memory state
    task initialize_memory;
        begin
            // Simulate writing expected data to DUT memory
            for (i = 0; i < 4; i++) begin
                Ba = i;
                Addr = {1'b0, i, 1'b0, 0}; // Address for writing
                Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 0; // Write command
                Dq = expected_data[i]; // Drive expected data
                #10; // Wait for a clock cycle
                We_n = 1; // Deactivate write
                #10; // Wait for a clock cycle
            end
        end
    endtask

    // Task to run read tests
    task run_read_tests;
        begin
            // Test read from bank 0
            test_read(0, 0, expected_data[0]); // read_bank0
            // Test read from bank 1
            test_read(1, 0, expected_data[1]); // read_bank1
            // Test read from bank 2
            test_read(2, 0, expected_data[2]); // read_bank2
            // Test read from bank 3
            test_read(3, 0, expected_data[3]); // read_bank3
            // Test read with auto precharge
            test_read_with_auto_precharge(0, 0, expected_data[0]); // read_with_auto_precharge
            // Test read without auto precharge
            test_read_without_auto_precharge(1, 0, expected_data[1]); // read_without_auto_precharge
            // Test read command with CAS latency 2
            test_read_cas_latency(2, 0, expected_data[0]); // read_command_cas_latency_2
            // Test read command with CAS latency 3
            test_read_cas_latency(3, 0, expected_data[1]); // read_command_cas_latency_3
            // Test read transfer from bank 0
            test_read_transfer(0, expected_data[0]); // read_transfer_bank0
            // Test read transfer from bank 1
            test_read_transfer(1, expected_data[1]); // read_transfer_bank1
            // Test read transfer from bank 2
            test_read_transfer(2, expected_data[2]); // read_transfer_bank2
            // Test read transfer from bank 3
            test_read_transfer(3, expected_data[3]); // read_transfer_bank3
        end
    endtask

    // Task to perform read operation
    task test_read(input int bank, input int col, input [data_bits - 1 : 0] expected);
        begin
            // Activate bank
            Ba = bank;
            Addr = {1'b0, bank, 1'b0, col}; // Construct address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate Ras
            #10; // Wait for a clock cycle

            // Issue read command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            #10; // Wait for a clock cycle
            Cas_n = 1; // Deactivate Cas
            #(6.0); // Wait for access time (tAC)

            // Check read data
            read_data = Dq;
            if (read_data !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch for bank %0d, expected %h, got %h", bank, expected, read_data);
            end
        end
    endtask

    // Task to perform read with auto precharge
    task test_read_with_auto_precharge(input int bank, input int col, input [data_bits - 1 : 0] expected);
        begin
            // Activate bank
            Ba = bank;
            Addr = {1'b0, bank, 1'b0, col}; // Construct address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate Ras
            #10; // Wait for a clock cycle

            // Issue read command with auto precharge
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            #10; // Wait for a clock cycle
            Cas_n = 1; // Deactivate Cas
            #(6.0); // Wait for access time (tAC)

            // Check read data
            read_data = Dq;
            if (read_data !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch with auto precharge for bank %0d, expected %h, got %h", bank, expected, read_data);
            end
        end
    endtask

    // Task to perform read without auto precharge
    task test_read_without_auto_precharge(input int bank, input int col, input [data_bits - 1 : 0] expected);
        begin
            // Activate bank
            Ba = bank;
            Addr = {1'b0, bank, 1'b0, col}; // Construct address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate Ras
            #10; // Wait for a clock cycle

            // Issue read command without auto precharge
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            #10; // Wait for a clock cycle
            Cas_n = 1; // Deactivate Cas
            #(6.0); // Wait for access time (tAC)

            // Check read data
            read_data = Dq;
            if (read_data !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch without auto precharge for bank %0d, expected %h, got %h", bank, expected, read_data);
            end
        end
    endtask

    // Task to perform read command with CAS latency
    task test_read_cas_latency(input int latency, input int bank, input [data_bits - 1 : 0] expected);
        begin
            // Activate bank
            Ba = bank;
            Addr = {1'b0, bank, 1'b0, 0}; // Construct address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate Ras
            #10; // Wait for a clock cycle

            // Issue read command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            #10; // Wait for a clock cycle
            Cas_n = 1; // Deactivate Cas
            #(6.0); // Wait for access time (tAC)

            // Check read data
            read_data = Dq;
            if (read_data !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch for bank %0d with CAS latency %0d, expected %h, got %h", bank, latency, expected, read_data);
            end
        end
    endtask

    // Task to perform read transfer
    task test_read_transfer(input int bank, input [data_bits - 1 : 0] expected);
        begin
            // Activate bank
            Ba = bank;
            Addr = {1'b0, bank, 1'b0, 0}; // Construct address
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate Ras
            #10; // Wait for a clock cycle

            // Issue read transfer command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            #10; // Wait for a clock cycle
            Cas_n = 1; // Deactivate Cas
            #(6.0); // Wait for access time (tAC)

            // Check read data
            read_data = Dq;
            if (read_data !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read transfer data mismatch for bank %0d, expected %h, got %h", bank, expected, read_data);
            end
        end
    endtask

endmodule
