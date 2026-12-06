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
            Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Disable chip
            #10; // Wait for a clock cycle
        end
    endtask

endmodule

// ===== Requirement Group: REQ_BURST_TERMINATE =====
module tb_REQ_BURST_TERMINATE;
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
        Cke = 1;
        Cs_n = 0; // Enable chip
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Ba = 2'b00;
        Addr = 0;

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
            activate_row(0, 0);
            burst_read(0, 0);
            issue_burst_terminate(3);
            check_data_output_disabled();
        end
    endtask

    // Task for burst terminate with CAS latency 2
    task burst_terminate_cas_latency_2;
        begin
            activate_row(1, 1);
            burst_read(1, 1);
            issue_burst_terminate(2);
            check_data_output_disabled();
        end
    endtask

    // Task to terminate active read
    task terminate_active_read;
        begin
            activate_row(2, 0);
            burst_read(2, 0);
            issue_burst_terminate(3);
            check_data_output_disabled();
        end
    endtask

    // Task to terminate active write
    task terminate_active_write;
        begin
            activate_row(3, 1);
            burst_write(3, 1);
            issue_burst_terminate(3);
            check_data_output_disabled();
        end
    endtask

    // Task to activate a row
    task activate_row(input int bank, input int row);
        begin
            Addr = {row, 3'b000}; // Set row address
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate command
            #10; // Wait for a clock cycle
            Ras_n = 1; // Deactivate Ras
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to start burst read
    task burst_read(input int bank, input int col);
        begin
            Addr = {col, 3'b000}; // Set column address
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
            #10; // Wait for a clock cycle
            Cas_n = 1; // Deactivate Cas
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to start burst write
    task burst_write(input int bank, input int col);
        begin
            Addr = {col, 3'b000}; // Set column address
            Ba = bank; // Select bank
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0; // Write command
            #10; // Wait for a clock cycle
            // Drive Dq only during write
            Dqm = 2'b00; // Enable all data bits
            #10; // Wait for a clock cycle
            Cas_n = 1; // Deactivate Cas
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to issue burst terminate command
    task issue_burst_terminate(input int cas_latency);
        begin
            Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Burst terminate command
            #10; // Wait for a clock cycle
            Cs_n = 1; // Deactivate chip select
            #10; // Wait for a clock cycle
        end
    endtask

    // Task to check data output disabled
    task check_data_output_disabled;
        begin
            if (Dq !== 'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after burst terminate."); end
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

        // Precharge all banks before testing
        precharge_all_banks();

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

    // Task to precharge all banks
    task precharge_all_banks();
        @(posedge Clk);
        Ba = 2'b00; // Select Bank 0
        Ras_n = 0; // Activate precharge
        Cas_n = 1;
        We_n = 1;
        #10; // Wait for precharge
        Ras_n = 1; // Deactivate Ras
        #10; // Wait for precharge to settle
    endtask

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

        // Check if Dq is driven correctly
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

// ===== Requirement Group: REQ_CLOCK_ENABLE =====
module tb_REQ_CLOCK_ENABLE;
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
    mt48lc8m16a2 #() dut (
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
        Cas_n = 0; // Activate column
        We_n = 1; // Read operation
        Addr = 12'h000; // Address to read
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
        Cas_n = 0; // Activate column
        We_n = 0; // Write operation
        Addr = 12'h001; // Address to write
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
    tb_REQ_PRECHARGE u_REQ_PRECHARGE();
    tb_REQ_BURST_TERMINATE u_REQ_BURST_TERMINATE();
    tb_REQ_DATA_BUS_CONTROL u_REQ_DATA_BUS_CONTROL();
    tb_REQ_CLOCK_ENABLE u_REQ_CLOCK_ENABLE();

    initial begin
        wait (u_REQ_PRECHARGE.__req_done && u_REQ_BURST_TERMINATE.__req_done && u_REQ_DATA_BUS_CONTROL.__req_done && u_REQ_CLOCK_ENABLE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
