`timescale 1ns/1ps

module tb_REQ_BURST_TERMINATE;
    // DUT interface
    logic [15:0] Dq;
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
    logic [15:0] read_data;
    logic [15:0] expected_data;
    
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
    
    // Task: Initialize all signals
    task automatic init_signals;
        begin
            Addr = 12'h000;
            Ba = 2'b00;
            Cke = 1'b1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Dqm = 2'b00;
            Dq = 16'hZ;
        end
    endtask
    
    // Task: Issue NOP command
    task automatic nop;
        begin
            @(negedge Clk);
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            @(posedge Clk);
        end
    endtask
    
    // Task: Issue load mode register command
    task automatic load_mode_reg(input [11:0] mode);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Addr = mode;
            Ba = 2'b00;
            @(posedge Clk);
            nop();
        end
    endtask
    
    // Task: Issue activate command
    task automatic activate(input [1:0] bank, input [11:0] row);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Ba = bank;
            Addr = row;
            @(posedge Clk);
            nop();
        end
    endtask
    
    // Task: Issue precharge command
    task automatic precharge(input [1:0] bank);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Ba = bank;
            Addr = 12'h400; // A10 = 1 for single bank precharge
            @(posedge Clk);
            nop();
        end
    endtask
    
    // Task: Issue read command
    task automatic read_cmd(input [1:0] bank, input [11:0] col, input logic auto_pre);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b1;
            Ba = bank;
            Addr = {auto_pre, col[10:0]};
            @(posedge Clk);
            nop();
        end
    endtask
    
    // Task: Issue write command
    task automatic write_cmd(input [1:0] bank, input [11:0] col, input logic auto_pre, input [15:0] data);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Ba = bank;
            Addr = {auto_pre, col[10:0]};
            Dq = data;
            @(posedge Clk);
            Dq = 16'hZ;
            nop();
        end
    endtask
    
    // Task: Issue burst terminate command
    task automatic burst_terminate;
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Ba = 2'b00;
            Addr = 12'h000;
            @(posedge Clk);
            nop();
        end
    endtask
    
    // Task: Wait for specified number of clock cycles
    task automatic wait_clocks(input int cycles);
        begin
            repeat(cycles) @(posedge Clk);
        end
    endtask
    
    // Task: Check DQ is high impedance
    task automatic check_dq_highz(input string context);
        begin
            #1;
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] DQ not high-Z after %s", context);
            end
        end
    endtask
    
    // Task: Check DQ has valid data
    task automatic check_dq_data(input [15:0] expected, input string context);
        begin
            #1;
            if (Dq !== expected) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] DQ mismatch in %s: expected %h, got %h", context, expected, Dq);
            end
        end
    endtask
    
    // Task: Setup bank for read/write operations
    task automatic setup_bank(input [1:0] bank, input [11:0] row, input [11:0] col, input [15:0] data);
        begin
            activate(bank, row);
            wait_clocks(3); // tRCD = 20ns, clock period = 10ns
            write_cmd(bank, col, 1'b0, data);
            wait_clocks(2);
            precharge(bank);
            wait_clocks(3); // tRP = 20ns
            activate(bank, row);
            wait_clocks(3); // tRCD = 20ns
        end
    endtask
    
    // Test 1: Burst terminate with CAS latency 3
    task automatic test_burst_terminate_cas_latency_3;
        begin
            $display("Testing burst terminate with CAS latency 3...");
            
            // Initialize
            init_signals();
            wait_clocks(2);
            
            // Load mode register: CAS latency = 3, burst length = 4
            load_mode_reg(12'h033); // CL=3, BL=4
            wait_clocks(3); // tMRD
            
            // Setup bank 0
            setup_bank(2'b00, 12'h000, 12'h000, 16'hA5A5);
            
            // Issue read command
            read_cmd(2'b00, 12'h000, 1'b0);
            
            // Wait for CAS latency - 1 cycles (data appears at CL=3)
            wait_clocks(2);
            
            // Check first data word
            check_dq_data(16'hA5A5, "CAS3 read first word");
            
            // Issue burst terminate
            burst_terminate();
            
            // Check DQ goes high-Z after burst terminate
            wait_clocks(1);
            check_dq_highz("CAS3 burst terminate");
            
            // Cleanup
            precharge(2'b00);
            wait_clocks(3);
            $display("  CAS latency 3 burst terminate test passed");
        end
    endtask
    
    // Test 2: Burst terminate with CAS latency 2
    task automatic test_burst_terminate_cas_latency_2;
        begin
            $display("Testing burst terminate with CAS latency 2...");
            
            // Initialize
            init_signals();
            wait_clocks(2);
            
            // Load mode register: CAS latency = 2, burst length = 4
            load_mode_reg(12'h022); // CL=2, BL=4
            wait_clocks(3); // tMRD
            
            // Setup bank 1
            setup_bank(2'b01, 12'h100, 12'h000, 16'hB6B6);
            
            // Issue read command
            read_cmd(2'b01, 12'h000, 1'b0);
            
            // Wait for CAS latency - 1 cycles (data appears at CL=2)
            wait_clocks(1);
            
            // Check first data word
            check_dq_data(16'hB6B6, "CAS2 read first word");
            
            // Issue burst terminate
            burst_terminate();
            
            // Check DQ goes high-Z after burst terminate
            wait_clocks(1);
            check_dq_highz("CAS2 burst terminate");
            
            // Cleanup
            precharge(2'b01);
            wait_clocks(3);
            $display("  CAS latency 2 burst terminate test passed");
        end
    endtask
    
    // Test 3: Terminate active read
    task automatic test_terminate_active_read;
        begin
            $display("Testing terminate active read...");
            
            // Initialize
            init_signals();
            wait_clocks(2);
            
            // Load mode register: CAS latency = 3, burst length = 8
            load_mode_reg(12'h033); // CL=3, BL=8
            wait_clocks(3); // tMRD
            
            // Setup bank 2
            setup_bank(2'b10, 12'h200, 12'h000, 16'hC7C7);
            
            // Issue read command
            read_cmd(2'b10, 12'h000, 1'b0);
            
            // Wait for CAS latency - 1 cycles
            wait_clocks(2);
            
            // Check first data word
            check_dq_data(16'hC7C7, "Active read first word");
            
            // Wait for second word in burst
            wait_clocks(1);
            check_dq_data(16'hC7C7, "Active read second word");
            
            // Issue burst terminate
            burst_terminate();
            
            // Check DQ goes high-Z
            wait_clocks(1);
            check_dq_highz("Active read burst terminate");
            
            // Cleanup
            precharge(2'b10);
            wait_clocks(3);
            $display("  Active read terminate test passed");
        end
    endtask
    
    // Test 4: Terminate active write
    task automatic test_terminate_active_write;
        begin
            $display("Testing terminate active write...");
            
            // Initialize
            init_signals();
            wait_clocks(2);
            
            // Load mode register: CAS latency = 3, burst length = 8
            load_mode_reg(12'h033); // CL=3, BL=8
            wait_clocks(3); // tMRD
            
            // Setup bank 3
            activate(2'b11, 12'h300);
            wait_clocks(3); // tRCD
            
            // Issue write command
            write_cmd(2'b11, 12'h000, 1'b0, 16'hD8D8);
            
            // Wait for write data to be accepted
            wait_clocks(2);
            
            // Issue burst terminate
            burst_terminate();
            
            // Verify write was successful by reading back
            wait_clocks(2);
            precharge(2'b11);
            wait_clocks(3);
            activate(2'b11, 12'h300);
            wait_clocks(3);
            
            // Read back data
            read_cmd(2'b11, 12'h000, 1'b0);
            wait_clocks(2);
            check_dq_data(16'hD8D8, "Write burst terminate readback");
            
            // Issue burst terminate to stop read
            burst_terminate();
            wait_clocks(1);
            check_dq_highz("Write burst terminate readback stop");
            
            // Cleanup
            precharge(2'b11);
            wait_clocks(3);
            $display("  Active write terminate test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Run all tests
        test_burst_terminate_cas_latency_3();
        test_burst_terminate_cas_latency_2();
        test_terminate_active_read();
        test_terminate_active_write();
        
        // All tests passed
        $display("PASS: [REQ_BURST_TERMINATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Testbench timeout");
    end
    
endmodule
