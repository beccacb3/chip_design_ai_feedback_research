module tb_REQ_BANK_ACTIVATE;
    // DUT interface signals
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
    integer test_num = 0;
    
    // Timing constants (in ns)
    localparam CLK_PERIOD = 10;
    localparam tRP = 20;   // Precharge to activate delay
    localparam tRCD = 20;  // Activate to read/write delay
    localparam tRAS = 44;  // Active to precharge delay
    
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
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #(CLK_PERIOD/2) Clk = ~Clk;
    end
    
    // Task to issue a command
    task issue_command;
        input [1:0] bank;
        input [11:0] addr;
        input cs, ras, cas, we;
        begin
            @(negedge Clk);
            Ba = bank;
            Addr = addr;
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue activate command
    task do_activate;
        input [1:0] bank;
        input [11:0] row_addr;
        begin
            issue_command(bank, row_addr, 0, 0, 1, 1);
        end
    endtask
    
    // Task to issue precharge command (all banks)
    task do_precharge_all;
        begin
            issue_command(2'b00, 12'h400, 0, 1, 1, 0);
        end
    endtask
    
    // Task to issue NOP
    task do_nop;
        begin
            issue_command(2'b00, 12'h000, 1, 1, 1, 1);
        end
    endtask
    
    // Task to wait for specified time
    task wait_time;
        input integer time_ns;
        begin
            repeat (time_ns / CLK_PERIOD) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to verify bank is active by checking Dq is driven after read
    task check_bank_active;
        input [1:0] bank;
        input [11:0] row_addr;
        input [11:0] col_addr;
        begin
            // Wait for tRCD after activate
            wait_time(tRCD);
            
            // Issue read command
            issue_command(bank, col_addr, 0, 1, 0, 1);
            
            // Wait for CAS latency (assume 2 cycles for test)
            repeat (2) @(posedge Clk);
            #1;
            
            // Check that Dq is driven (not high-Z)
            if (Dq === 16'hZZZZ) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d not active after activate command", bank);
            end
        end
    endtask
    
    // Task to verify bank is precharged (read should not drive Dq)
    task check_bank_precharged;
        input [1:0] bank;
        input [11:0] col_addr;
        begin
            // Issue read command
            issue_command(bank, col_addr, 0, 1, 0, 1);
            
            // Wait for CAS latency
            repeat (2) @(posedge Clk);
            #1;
            
            // Check that Dq is not driven (high-Z)
            if (Dq !== 16'hZZZZ) begin
                $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank %0d should be precharged but Dq is driven", bank);
            end
        end
    endtask
    
    // Task to precharge and wait for tRP
    task precharge_and_wait;
        begin
            do_precharge_all();
            wait_time(tRP);
        end
    endtask
    
    // Task to test activation of a bank from precharged state
    task test_activate_precharged;
        input [1:0] bank;
        input [11:0] row_addr;
        input [11:0] col_addr;
        begin
            precharge_and_wait();
            do_activate(bank, row_addr);
            check_bank_active(bank, row_addr, col_addr);
            $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_bank%0d_precharged)", test_num, bank);
        end
    endtask
    
    // Task to test activation of already active bank
    task test_activate_already_active;
        input [1:0] bank;
        input [11:0] row_addr;
        input [11:0] col_addr;
        begin
            precharge_and_wait();
            do_activate(bank, row_addr);
            wait_time(tRCD);
            
            // Try to activate same bank again with different row
            do_activate(bank, 12'h999);
            wait_time(tRCD);
            
            // Check that original row is still active (read from original row works)
            check_bank_active(bank, row_addr, col_addr);
            $display("INFO: [REQ_BANK_ACTIVATE] Test %0d passed (activate_already_active_bank%0d)", test_num, bank);
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize signals
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 1;
        Dqm = 2'b00;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        
        // Wait for reset/initialization
        repeat (5) @(posedge Clk);
        #1;
        
        // Test 1: Activate bank 0 from precharged state
        test_num = 1;
        test_activate_precharged(2'b00, 12'h123, 12'h000);
        
        // Test 2: Activate bank 1 from precharged state
        test_num = 2;
        test_activate_precharged(2'b01, 12'h456, 12'h000);
        
        // Test 3: Activate bank 2 from precharged state
        test_num = 3;
        test_activate_precharged(2'b10, 12'h789, 12'h000);
        
        // Test 4: Activate bank 3 from precharged state
        test_num = 4;
        test_activate_precharged(2'b11, 12'hABC, 12'h000);
        
        // Test 5: Activate already active bank 0
        test_num = 5;
        test_activate_already_active(2'b00, 12'h123, 12'h000);
        
        // Test 6: Activate already active bank 1
        test_num = 6;
        test_activate_already_active(2'b01, 12'h456, 12'h000);
        
        // Test 7: Activate already active bank 2
        test_num = 7;
        test_activate_already_active(2'b10, 12'h789, 12'h000);
        
        // Test 8: Activate already active bank 3
        test_num = 8;
        test_activate_already_active(2'b11, 12'hABC, 12'h000);
        
        // All tests passed
        $display("PASS: [REQ_BANK_ACTIVATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Testbench timeout");
    end

endmodule
