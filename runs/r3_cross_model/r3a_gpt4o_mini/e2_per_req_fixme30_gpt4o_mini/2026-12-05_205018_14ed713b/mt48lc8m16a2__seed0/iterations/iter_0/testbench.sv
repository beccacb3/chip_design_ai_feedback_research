`timescale 1ns/1ps

// ===== Requirement Group: REQ_PRECHARGE =====
module tb_REQ_PRECHARGE;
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

    // DUT Instance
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

    // Clock Generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk; // 10 time units clock period
    end

    // Test Procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 0; // Enable chip
        We_n = 1; // Not a write
        Ras_n = 1; // Not activate
        Cas_n = 1; // Not read
        Dqm = 2'b00; // No masking
        Addr = 0;
        Ba = 0;

        // Test Precharge All Banks
        precharge_all_banks();
        // Test Precharge Individual Banks
        precharge_bank(0);
        precharge_bank(1);
        precharge_bank(2);
        precharge_bank(3);
        // Test Precharge Active Banks
        precharge_active_bank(0);
        precharge_active_bank(1);
        precharge_active_bank(2);
        precharge_active_bank(3);
        // Test Precharge All with Active Bank
        precharge_all_with_active_bank();

        $display("PASS: [REQ_PRECHARGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to Precharge All Banks
    task precharge_all_banks;
        begin
            // Activate all banks first
            activate_all_banks();
            // Precharge all banks
            Addr = 12'h000; // Address for precharge command
            Ba = 2'b11; // A10 high for all banks
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Precharge command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle

            // Check bank states
            if (dut.Pc_b0 !== 1 || dut.Pc_b1 !== 1 || dut.Pc_b2 !== 1 || dut.Pc_b3 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge all banks failed"); end
        end
    endtask

    // Task to Precharge a Specific Bank
    task precharge_bank(input int bank);
        begin
            // Activate the bank first
            activate_bank(bank);
            // Precharge the specified bank
            Addr = 12'h000; // Address for precharge command
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Precharge command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle

            // Check bank state
            if (bank == 0 && dut.Pc_b0 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge bank 0 failed"); end
            else if (bank == 1 && dut.Pc_b1 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge bank 1 failed"); end
            else if (bank == 2 && dut.Pc_b2 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge bank 2 failed"); end
            else if (bank == 3 && dut.Pc_b3 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge bank 3 failed"); end
        end
    endtask

    // Task to Precharge Active Bank
    task precharge_active_bank(input int bank);
        begin
            // Activate the bank
            activate_bank(bank);
            // Precharge the bank
            Addr = 12'h000; // Address for precharge command
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Precharge command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle

            // Check bank state
            if (bank == 0 && dut.Pc_b0 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge active bank 0 failed"); end
            else if (bank == 1 && dut.Pc_b1 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge active bank 1 failed"); end
            else if (bank == 2 && dut.Pc_b2 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge active bank 2 failed"); end
            else if (bank == 3 && dut.Pc_b3 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge active bank 3 failed"); end
        end
    endtask

    // Task to Precharge All with Active Bank
    task precharge_all_with_active_bank;
        begin
            // Activate all banks first
            activate_all_banks();
            // Precharge all banks
            Addr = 12'h000; // Address for precharge command
            Ba = 2'b11; // A10 high for all banks
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Precharge command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle

            // Check bank states
            if (dut.Pc_b0 !== 1 || dut.Pc_b1 !== 1 || dut.Pc_b2 !== 1 || dut.Pc_b3 !== 1) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Precharge all with active bank failed"); end
        end
    endtask

    // Task to Activate All Banks
    task activate_all_banks;
        begin
            for (int i = 0; i < 4; i++) begin
                activate_bank(i);
            end
        end
    endtask

    // Task to Activate a Specific Bank
    task activate_bank(input int bank);
        begin
            Addr = 12'h000; // Address for activate command
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle
        end
    endtask

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;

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

    // Test variables
    reg [data_bits - 1 : 0] expected_data;
    reg [data_bits - 1 : 0] read_data;
    integer i;

    // Task to perform a read operation
    task perform_read(input [addr_bits - 1 : 0] address, input [1:0] bank, input [1:0] dqm_mask);
        begin
            // Activate the bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; Ba = bank; Addr = address; Cke = 1;
            #10; // Wait for one clock cycle
            Ras_n = 1; // Deactivate Ras

            // Issue read command
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; Ba = bank; Addr = address; Dqm = dqm_mask;
            #10; // Wait for one clock cycle

            // Read data after access time
            read_data = Dq; // Sample data from Dq
            #6; // Wait for tAC
            if (Dqm == 2'b00) begin // Check if DQM is not masking
                if (read_data !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch at address %h, expected %h, got %h", address, expected_data, read_data); end
                end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;

        // Initialize memory with known values
        // Assuming a simple initialization for demonstration
        expected_data = 16'hABCD; // Example data for testing
        Addr = 12'h000; // Address for testing
        Ba = 2'b00; // Bank 0

        // Activate bank 0
        Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; #10;
        Ras_n = 1; // Deactivate Ras

        // Perform read operations
        perform_read(Addr, Ba, 2'b00); // Read without masking
        perform_read(Addr, Ba, 2'b01); // Read with masking on byte lane 0
        perform_read(Addr, Ba, 2'b10); // Read with masking on byte lane 1
        perform_read(Addr, Ba, 2'b11); // Read with masking on both byte lanes

        // Additional read scenarios
        for (i = 0; i < 4; i++) begin
            Ba = i[1:0]; // Change bank
            perform_read(Addr, Ba, 2'b00); // Read from different banks
        end

        // Final check
        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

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

        // Test scenarios
        test_read_output_enabled();
        test_output_disabled_driver_released();
        test_read_unmasked();
        test_read_low_byte_masked();
        test_read_high_byte_masked();
        test_read_both_bytes_masked();

        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to perform read operation with output enabled
    task test_read_output_enabled();
        // Activate row
        @(posedge Clk);
        Addr = 12'h000; // Row address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        Cas_n = 1;
        We_n = 1;
        #10; // Wait for activation

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        We_n = 1; // Read
        #10; // Wait for read

        // Check if Dq is driven
        if (Dq !== 16'hXXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled: Dq not driven correctly."); end
        end
    endtask

    // Task to test output disabled and driver released
    task test_output_disabled_driver_released();
        // Disable output
        @(posedge Clk);
        Dqm = 2'b11; // Mask all
        #10; // Wait for masking

        // Check if Dq is high impedance
        if (Dq !== 16'hZZZZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] output_disabled_driver_released: Dq not high impedance."); end
        end
    endtask

    // Task to test read unmasked
    task test_read_unmasked();
        // Enable output
        @(posedge Clk);
        Dqm = 2'b00; // No masking
        Addr = 12'h001; // Next address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        #10; // Wait for activation

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        We_n = 1; // Read
        #10; // Wait for read

        // Check if Dq is driven correctly
        if (Dq !== 16'hXXXX) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_unmasked: Dq not driven correctly."); end
        end
    endtask

    // Task to test read with low byte masked
    task test_read_low_byte_masked();
        // Enable output
        @(posedge Clk);
        Dqm = 2'b01; // Mask low byte
        Addr = 12'h002; // Next address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        #10; // Wait for activation

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        We_n = 1; // Read
        #10; // Wait for read

        // Check if low byte is masked
        if (Dq[7:0] !== 8'hZZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked: Low byte not masked."); end
        end
    endtask

    // Task to test read with high byte masked
    task test_read_high_byte_masked();
        // Enable output
        @(posedge Clk);
        Dqm = 2'b10; // Mask high byte
        Addr = 12'h003; // Next address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        #10; // Wait for activation

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        We_n = 1; // Read
        #10; // Wait for read

        // Check if high byte is masked
        if (Dq[15:8] !== 8'hZZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked: High byte not masked."); end
        end
    endtask

    // Task to test read with both bytes masked
    task test_read_both_bytes_masked();
        // Enable output
        @(posedge Clk);
        Dqm = 2'b11; // Mask both bytes
        Addr = 12'h004; // Next address
        Ba = 2'b00; // Bank 0
        Ras_n = 0; // Activate
        #10; // Wait for activation

        // Read command
        @(posedge Clk);
        Ras_n = 1; // Deactivate Ras
        Cas_n = 0; // Read command
        We_n = 1; // Read
        #10; // Wait for read

        // Check if both bytes are masked
        if (Dq !== 16'hZZZZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_both_bytes_masked: Both bytes not masked."); end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module mt48lc8m16a2_combined_tb;
    tb_REQ_PRECHARGE u_REQ_PRECHARGE();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_DATA_BUS_CONTROL u_REQ_DATA_BUS_CONTROL();

    initial begin
        wait (u_REQ_PRECHARGE.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_DATA_BUS_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
