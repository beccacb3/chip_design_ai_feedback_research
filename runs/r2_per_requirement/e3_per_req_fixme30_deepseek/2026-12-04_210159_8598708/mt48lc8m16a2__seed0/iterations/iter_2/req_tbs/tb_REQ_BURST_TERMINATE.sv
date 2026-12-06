`timescale 1ns/1ps

module tb_REQ_BURST_TERMINATE;
    // DUT interface
    wire [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] expected_data;
    logic [15:0] read_data;
    logic        dq_driven;
    logic [15:0] dq_drive;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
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
    
    // Continuous assignment for bidirectional Dq
    assign Dq = dq_driven ? dq_drive : 16'hZ;
    
    // Task to initialize signals
    task initialize_signals;
        begin
            Addr = 12'h000;
            Ba = 2'b00;
            Cke = 1'b1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Dqm = 2'b00;
            dq_drive = 16'h0000;
            dq_driven = 1'b0;
            expected_data = 16'h0000;
            read_data = 16'h0000;
        end
    endtask
    
    // Task to issue NOP command
    task nop_cmd;
        begin
            @(negedge Clk);
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            dq_driven = 1'b0;
        end
    endtask
    
    // Task to issue activate command
    task activate_cmd(input [1:0] bank, input [11:0] row);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Ba = bank;
            Addr = row;
            dq_driven = 1'b0;
        end
    endtask
    
    // Task to issue write command
    task write_cmd(input [1:0] bank, input [11:0] col, input [15:0] data, input [1:0] dqm);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Ba = bank;
            Addr = col;
            Dqm = dqm;
            dq_drive = data;
            dq_driven = 1'b1;
        end
    endtask
    
    // Task to issue read command
    task read_cmd(input [1:0] bank, input [11:0] col, input [1:0] dqm);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b1;
            Ba = bank;
            Addr = col;
            Dqm = dqm;
            dq_driven = 1'b0;
        end
    endtask
    
    // Task to issue precharge command (single bank)
    task precharge_cmd(input [1:0] bank);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Ba = bank;
            Addr = 12'h400; // bit 10 for single bank precharge
            dq_driven = 1'b0;
        end
    endtask
    
    // Task to issue precharge all command
    task precharge_all_cmd;
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Ba = 2'b00;
            Addr = 12'hC00; // bit 10 = 1 for all banks
            dq_driven = 1'b0;
        end
    endtask
    
    // Task to issue burst terminate command
    task burst_terminate_cmd;
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Ba = 2'b00;
            Addr = 12'h000;
            dq_driven = 1'b0;
        end
    endtask
    
    // Task to issue load mode register command
    task load_mode_reg(input [11:0] mode);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Ba = 2'b00;
            Addr = mode;
            dq_driven = 1'b0;
        end
    endtask
    
    // Task to wait for CAS latency cycles
    task wait_cl_cycles(input int cl);
        begin
            repeat(cl) @(negedge Clk);
        end
    endtask
    
    // Task to check DQ is high-Z (not driven)
    task check_dq_highz(input string scenario);
        begin
            @(posedge Clk);
            #1;
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] %s: DQ should be high-Z after burst terminate, got %h", scenario, Dq);
            end
        end
    endtask
    
    // Task to check DQ has valid data
    task check_dq_data(input [15:0] expected, input string scenario);
        begin
            @(posedge Clk);
            #1;
            if (Dq !== expected) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] %s: Expected %h, got %h", scenario, expected, Dq);
            end
        end
    endtask
    
    // Task to setup SDRAM with proper initialization sequence
    task setup_sdram(input [11:0] mode_reg);
        begin
            // Precharge all banks
            precharge_all_cmd;
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Load mode register
            load_mode_reg(mode_reg);
            nop_cmd;
            nop_cmd;
            nop_cmd;
        end
    endtask
    
    // Task to write data to a bank
    task write_data(input [1:0] bank, input [11:0] row, input [11:0] col, input [15:0] data);
        begin
            // Activate row
            activate_cmd(bank, row);
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Write data
            write_cmd(bank, col, data, 2'b00);
            nop_cmd;
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Precharge
            precharge_cmd(bank);
            nop_cmd;
            nop_cmd;
            nop_cmd;
        end
    endtask
    
    // Test scenario: burst_terminate_cas_latency_3
    task test_burst_terminate_cl3;
        begin
            // Setup with CAS latency 3, burst length 4
            setup_sdram(12'b000_011_011_000); // CL=3, BL=4
            
            // Write data to bank 0, row 0, col 0
            write_data(2'b00, 12'h000, 12'h000, 16'hA5A5);
            
            // Activate for read
            activate_cmd(2'b00, 12'h000);
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Read command
            read_cmd(2'b00, 12'h000, 2'b00);
            nop_cmd;
            nop_cmd;
            
            // Wait for CAS latency 3
            wait_cl_cycles(3);
            
            // Check first data
            check_dq_data(16'hA5A5, "burst_terminate_cas_latency_3 first data");
            
            // Issue burst terminate
            burst_terminate_cmd;
            
            // Wait for CAS latency cycles for terminate to take effect
            wait_cl_cycles(3);
            
            // Check DQ goes high-Z after terminate
            check_dq_highz("burst_terminate_cas_latency_3");
            
            // Cleanup
            precharge_cmd(2'b00);
            nop_cmd;
            nop_cmd;
            nop_cmd;
        end
    endtask
    
    // Test scenario: burst_terminate_cas_latency_2
    task test_burst_terminate_cl2;
        begin
            // Setup with CAS latency 2, burst length 4
            setup_sdram(12'b000_010_011_000); // CL=2, BL=4
            
            // Write data to bank 1, row 1, col 1
            write_data(2'b01, 12'h001, 12'h001, 16'h3C3C);
            
            // Activate for read
            activate_cmd(2'b01, 12'h001);
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Read command
            read_cmd(2'b01, 12'h001, 2'b00);
            nop_cmd;
            nop_cmd;
            
            // Wait for CAS latency 2
            wait_cl_cycles(2);
            
            // Check first data
            check_dq_data(16'h3C3C, "burst_terminate_cas_latency_2 first data");
            
            // Issue burst terminate
            burst_terminate_cmd;
            
            // Wait for CAS latency cycles for terminate to take effect
            wait_cl_cycles(2);
            
            // Check DQ goes high-Z after terminate
            check_dq_highz("burst_terminate_cas_latency_2");
            
            // Cleanup
            precharge_cmd(2'b01);
            nop_cmd;
            nop_cmd;
            nop_cmd;
        end
    endtask
    
    // Test scenario: terminate_active_read
    task test_terminate_active_read;
        begin
            // Setup with CAS latency 3, burst length 8
            setup_sdram(12'b000_011_100_000); // CL=3, BL=8
            
            // Write data to bank 2, row 2, col 2
            write_data(2'b10, 12'h002, 12'h002, 16'hF0F0);
            
            // Activate for read
            activate_cmd(2'b10, 12'h002);
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Read command
            read_cmd(2'b10, 12'h002, 2'b00);
            nop_cmd;
            nop_cmd;
            
            // Wait for CAS latency 3
            wait_cl_cycles(3);
            
            // Check first data
            check_dq_data(16'hF0F0, "terminate_active_read first data");
            
            // Issue burst terminate during active read
            burst_terminate_cmd;
            
            // Wait for CAS latency cycles for terminate to take effect
            wait_cl_cycles(3);
            
            // Check DQ goes high-Z after terminate
            check_dq_highz("terminate_active_read");
            
            // Cleanup
            precharge_cmd(2'b10);
            nop_cmd;
            nop_cmd;
            nop_cmd;
        end
    endtask
    
    // Test scenario: terminate_active_write
    task test_terminate_active_write;
        begin
            // Setup with CAS latency 3, burst length 4
            setup_sdram(12'b000_011_011_000); // CL=3, BL=4
            
            // Activate bank 3, row 3
            activate_cmd(2'b11, 12'h003);
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Start write burst with data
            write_cmd(2'b11, 12'h003, 16'h1234, 2'b00);
            nop_cmd;
            nop_cmd;
            
            // Issue burst terminate during write
            burst_terminate_cmd;
            
            // Wait for write recovery
            nop_cmd;
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Precharge
            precharge_cmd(2'b11);
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Activate again for read
            activate_cmd(2'b11, 12'h003);
            nop_cmd;
            nop_cmd;
            nop_cmd;
            
            // Read back
            read_cmd(2'b11, 12'h003, 2'b00);
            nop_cmd;
            nop_cmd;
            
            // Wait for CAS latency 3
            wait_cl_cycles(3);
            
            // Check data - should be 1234 (first write data)
            check_dq_data(16'h1234, "terminate_active_write data check");
            
            // Cleanup
            precharge_cmd(2'b11);
            nop_cmd;
            nop_cmd;
            nop_cmd;
        end
    endtask
    
    // Main test sequence
    initial begin
        initialize_signals;
        nop_cmd;
        nop_cmd;
        
        // Run all test scenarios
        test_burst_terminate_cl3;
        test_burst_terminate_cl2;
        test_terminate_active_read;
        test_terminate_active_write;
        
        // All tests passed
        $display("PASS: [REQ_BURST_TERMINATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Testbench timeout");
    end
    
endmodule
