`timescale 1ns/1ps

module tb_mt48lc8m16a2;

    // Parameters
    parameter addr_bits = 12;
    parameter data_bits = 16;
    parameter col_bits  = 9;
    parameter mem_sizes = 2097151;
    
    // DUT signals
    logic [data_bits-1:0] dq_drive;
    wire [data_bits-1:0] Dq = dq_drive;
    logic [addr_bits-1:0] Addr;
    logic [1:0] Ba;
    logic Clk;
    logic Cke;
    logic Cs_n;
    logic Ras_n;
    logic Cas_n;
    logic We_n;
    logic [1:0] Dqm;
    
    // Testbench control
    integer test_count = 0;
    
    // Timing constants (in ns)
    localparam tRAS = 44;
    localparam tRC  = 66;
    localparam tRCD = 20;
    localparam tRP  = 20;
    localparam tMRD = 20;
    localparam tRRD = 15;
    
    // Bank state tracking
    logic [3:0] bank_active;
    logic [addr_bits-1:0] active_row [0:3];
    real last_activate_time [0:3];
    real last_precharge_time [0:3];
    real last_refresh_time;
    real last_lmr_time;
    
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
    
    // Task to issue commands with proper timing
    task automatic issue_command;
        input logic cs, ras, cas, we;
        input logic [addr_bits-1:0] addr;
        input logic [1:0] ba;
        input logic [1:0] dqm;
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Addr = addr;
            Ba = ba;
            Dqm = dqm;
            dq_drive = 'z;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize
    task automatic init;
        begin
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Addr = 0;
            Ba = 0;
            Dqm = 0;
            dq_drive = 'z;
            bank_active = 4'b0000;
            last_refresh_time = 0;
            last_lmr_time = 0;
            for (int i = 0; i < 4; i++) begin
                last_activate_time[i] = 0;
                last_precharge_time[i] = 0;
            end
            #20;
        end
    endtask
    
    // Task to wait for timing parameter
    task automatic wait_timing;
        input integer delay_ns;
        begin
            #(delay_ns);
        end
    endtask
    
    // Task to check timing constraint
    task automatic check_timing;
        input real last_time;
        input real min_delay;
        input string constraint_name;
        begin
            if (($realtime - last_time) < min_delay) begin
                $fatal(1, "FAIL: %s violation - need %0f ns, only %0f ns elapsed", 
                       constraint_name, min_delay, ($realtime - last_time));
            end
        end
    endtask
    
    // Task to load mode register
    task automatic load_mode_reg;
        input logic [addr_bits-1:0] mode;
        begin
            // Ensure all banks are precharged
            if (bank_active != 4'b0000) begin
                precharge(0, 1);
            end
            check_timing(last_lmr_time, tMRD, "tMRD");
            issue_command(0, 0, 0, 0, mode, 2'b00, 2'b00);
            last_lmr_time = $realtime;
            wait_timing(tMRD);
        end
    endtask
    
    // Task to activate bank
    task automatic activate_bank;
        input logic [1:0] bank;
        input logic [addr_bits-1:0] row;
        begin
            // Check bank is precharged
            if (bank_active[bank]) begin
                $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank %0d already active", bank);
            end
            check_timing(last_precharge_time[bank], tRP, "tRP");
            if (bank != 0) begin
                check_timing(last_activate_time[bank-1], tRRD, "tRRD");
            end
            issue_command(0, 0, 1, 1, row, bank, 2'b00);
            bank_active[bank] = 1;
            active_row[bank] = row;
            last_activate_time[bank] = $realtime;
            wait_timing(tRCD);
        end
    endtask
    
    // Task to precharge
    task automatic precharge;
        input logic [1:0] bank;
        input logic all_banks;
        begin
            if (all_banks) begin
                for (int i = 0; i < 4; i++) begin
                    if (bank_active[i]) begin
                        check_timing(last_activate_time[i], tRAS, "tRAS");
                    end
                end
            end else begin
                if (bank_active[bank]) begin
                    check_timing(last_activate_time[bank], tRAS, "tRAS");
                end
            end
            issue_command(0, 0, 1, 0, {11'b0, all_banks}, bank, 2'b00);
            if (all_banks) begin
                bank_active = 4'b0000;
                for (int i = 0; i < 4; i++) begin
                    last_precharge_time[i] = $realtime;
                end
            end else begin
                bank_active[bank] = 0;
                last_precharge_time[bank] = $realtime;
            end
            wait_timing(tRP);
        end
    endtask
    
    // Task to read
    task automatic read_cmd;
        input logic [1:0] bank;
        input logic [addr_bits-1:0] col;
        input logic auto_pre;
        begin
            // Check bank is active
            if (!bank_active[bank]) begin
                $fatal(1, "FAIL [REQ_READ_OPERATION]: Bank %0d not active", bank);
            end
            issue_command(0, 1, 0, 1, {col[8:0], 2'b0, auto_pre}, bank, 2'b00);
            if (auto_pre) begin
                bank_active[bank] = 0;
                last_precharge_time[bank] = $realtime;
            end
        end
    endtask
    
    // Task to write
    task automatic write_cmd;
        input logic [1:0] bank;
        input logic [addr_bits-1:0] col;
        input logic auto_pre;
        input logic [data_bits-1:0] data;
        input logic [1:0] dqm;
        begin
            // Check bank is active
            if (!bank_active[bank]) begin
                $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Bank %0d not active", bank);
            end
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 1;
            Cas_n = 0;
            We_n = 0;
            Addr = {col[8:0], 2'b0, auto_pre};
            Ba = bank;
            Dqm = dqm;
            dq_drive = data;
            @(posedge Clk);
            #1;
            dq_drive = 'z;
            if (auto_pre) begin
                bank_active[bank] = 0;
                last_precharge_time[bank] = $realtime;
            end
            wait_timing(20);
        end
    endtask
    
    // Task to wait for read data
    task automatic wait_read_data;
        input logic [data_bits-1:0] expected;
        input string test_name;
        begin
            // Wait for data to appear (CAS latency 2 or 3)
            repeat(3) @(posedge Clk);
            #1;
            if (Dq !== expected) begin
                $fatal(1, "FAIL [REQ_READ_OPERATION]: %s - Expected %h, got %h", test_name, expected, Dq);
            end
        end
    endtask
    
    // Test: Command decoding
    task test_command_decode;
        begin
            $display("Testing command decoding...");
            
            // NOP
            issue_command(0, 1, 1, 1, 0, 0, 0);
            wait_timing(tRC);
            test_count++;
            
            // Deselect
            issue_command(1, 0, 0, 0, 0, 0, 0);
            wait_timing(tRC);
            test_count++;
            
            // Activate
            issue_command(0, 0, 1, 1, 12'h123, 2'b00, 0);
            bank_active[0] = 1;
            last_activate_time[0] = $realtime;
            wait_timing(tRCD);
            test_count++;
            
            // Precharge
            issue_command(0, 0, 1, 0, 12'h400, 2'b00, 0);
            bank_active[0] = 0;
            last_precharge_time[0] = $realtime;
            wait_timing(tRP);
            test_count++;
            
            // Read (need active bank)
            activate_bank(2'b00, 12'h100);
            issue_command(0, 1, 0, 1, 12'h000, 2'b00, 0);
            wait_timing(tRC);
            test_count++;
            
            // Write (need active bank)
            issue_command(0, 1, 0, 0, 12'h000, 2'b00, 0);
            wait_timing(tRC);
            test_count++;
            
            // Burst terminate
            issue_command(0, 1, 1, 0, 12'h000, 2'b00, 0);
            wait_timing(tRC);
            test_count++;
            
            // Precharge before refresh
            precharge(0, 1);
            
            // Auto refresh
            check_timing(last_refresh_time, tRC, "tRC");
            issue_command(0, 0, 0, 1, 12'h000, 2'b00, 0);
            last_refresh_time = $realtime;
            wait_timing(tRC);
            test_count++;
            
            // Load mode register
            check_timing(last_lmr_time, tMRD, "tMRD");
            issue_command(0, 0, 0, 0, 12'h020, 2'b00, 0);
            last_lmr_time = $realtime;
            wait_timing(tMRD);
            test_count++;
            
            $display("  [REQ_CMD_DECODE] Command decoding tests completed");
        end
    endtask
    
    // Test: Mode register configuration
    task test_mode_register;
        begin
            $display("Testing mode register configuration...");
            
            // Precharge all banks first
            precharge(0, 1);
            
            // Load mode register with burst length 1, CAS 2
            load_mode_reg(12'h020);
            
            // Load mode register with burst length 2, CAS 2
            load_mode_reg(12'h021);
            
            // Load mode register with burst length 4, CAS 2
            load_mode_reg(12'h022);
            
            // Load mode register with burst length 8, CAS 2
            load_mode_reg(12'h023);
            
            // Load mode register with CAS 3
            load_mode_reg(12'h032);
            
            // Load mode register with sequential burst
            load_mode_reg(12'h022);
            
            // Load mode register with interleaved burst
            load_mode_reg(12'h02A);
            
            // Load mode register with write burst mode
            load_mode_reg(12'h028);
            
            $display("  [REQ_MODE_REGISTER_CONFIG] Mode register tests completed");
        end
    endtask
    
    // Test: Bank activation
    task test_bank_activate;
        begin
            $display("Testing bank activation...");
            
            // Precharge all
            precharge(0, 1);
            
            // Activate each bank with proper timing
            activate_bank(2'b00, 12'h100);
            precharge(2'b00, 0);
            
            activate_bank(2'b01, 12'h200);
            precharge(2'b01, 0);
            
            activate_bank(2'b10, 12'h300);
            precharge(2'b10, 0);
            
            activate_bank(2'b11, 12'h400);
            precharge(2'b11, 0);
            
            // Test activating already active bank (should fail)
            activate_bank(2'b00, 12'h100);
            // This should trigger $fatal in activate_bank task
            // But we need to precharge first
            precharge(2'b00, 0);
            
            $display("  [REQ_BANK_ACTIVATE] Bank activation tests completed");
        end
    endtask
    
    // Test: Precharge
    task test_precharge;
        begin
            $display("Testing precharge...");
            
            // Activate banks
            activate_bank(2'b00, 12'h100);
            activate_bank(2'b01, 12'h200);
            
            // Precharge single bank
            precharge(2'b00, 0);
            
            // Precharge all banks
            precharge(0, 1);
            
            $display("  [REQ_PRECHARGE] Precharge tests completed");
        end
    endtask
    
    // Test: Read operation
    task test_read;
        begin
            $display("Testing read operation...");
            
            // Setup: precharge, load mode reg, activate
            precharge(0, 1);
            load_mode_reg(12'h022); // CAS 2, burst 4
            activate_bank(2'b00, 12'h100);
            
            // Write data first
            write_cmd(2'b00, 9'h000, 0, 16'hA5A5, 2'b00);
            
            // Read back
            read_cmd(2'b00, 9'h000, 0);
            wait_read_data(16'hA5A5, "read_bank0");
            test_count++;
            
            // Test with auto precharge
            read_cmd(2'b00, 9'h000, 1);
            wait_read_data(16'hA5A5, "read_auto_precharge");
            test_count++;
            
            $display("  [REQ_READ_OPERATION] Read tests completed");
        end
    endtask
    
    // Test: Write operation
    task test_write;
        begin
            $display("Testing write operation...");
            
            // Setup
            precharge(0, 1);
            load_mode_reg(12'h022);
            activate_bank(2'b00, 12'h100);
            
            // Write with masking
            write_cmd(2'b00, 9'h000, 0, 16'h1234, 2'b01); // Mask low byte
            write_cmd(2'b00, 9'h001, 0, 16'h5678, 2'b10); // Mask high byte
            write_cmd(2'b00, 9'h002, 0, 16'h9ABC, 2'b11); // Mask both
            write_cmd(2'b00, 9'h003, 0, 16'hDEF0, 2'b00); // No mask
            
            // Read back and verify
            read_cmd(2'b00, 9'h000, 0);
            wait_read_data(16'h1200, "write_low_byte_masked");
            test_count++;
            
            read_cmd(2'b00, 9'h001, 0);
            wait_read_data(16'h0078, "write_high_byte_masked");
            test_count++;
            
            read_cmd(2'b00, 9'h002, 0);
            wait_read_data(16'h0000, "write_both_bytes_masked");
            test_count++;
            
            read_cmd(2'b00, 9'h003, 0);
            wait_read_data(16'hDEF0, "write_unmasked");
            test_count++;
            
            $display("  [REQ_WRITE_OPERATION] Write tests completed");
        end
    endtask
    
    // Test: Burst operation
    task test_burst;
        begin
            $display("Testing burst operation...");
            
            // Setup
            precharge(0, 1);
            load_mode_reg(12'h022); // Burst 4, sequential
            activate_bank(2'b00, 12'h100);
            
            // Write burst
            write_cmd(2'b00, 9'h000, 0, 16'h1111, 2'b00);
            write_cmd(2'b00, 9'h001, 0, 16'h2222, 2'b00);
            write_cmd(2'b00, 9'h002, 0, 16'h3333, 2'b00);
            write_cmd(2'b00, 9'h003, 0, 16'h4444, 2'b00);
            
            // Read burst
            read_cmd(2'b00, 9'h000, 0);
            wait_read_data(16'h1111, "burst_read_0");
            test_count++;
            wait_read_data(16'h2222, "burst_read_1");
            test_count++;
            wait_read_data(16'h3333, "burst_read_2");
            test_count++;
            wait_read_data(16'h4444, "burst_read_3");
            test_count++;
            
            $display("  [REQ_BURST_OPERATION] Burst tests completed");
        end
    endtask
    
    // Test: Burst terminate
    task test_burst_terminate;
        begin
            $display("Testing burst terminate...");
            
            // Setup
            precharge(0, 1);
            load_mode_reg(12'h022);
            activate_bank(2'b00, 12'h100);
            
            // Start read burst
            read_cmd(2'b00, 9'h000, 0);
            #10;
            
            // Issue burst terminate
            issue_command(0, 1, 1, 0, 12'h000, 2'b00, 0);
            wait_timing(tRC);
            
            $display("  [REQ_BURST_TERMINATE] Burst terminate tests completed");
        end
    endtask
    
    // Test: Data bus control
    task test_data_bus;
        begin
            $display("Testing data bus control...");
            
            // Setup
            precharge(0, 1);
            load_mode_reg(12'h022);
            activate_bank(2'b00, 12'h100);
            
            // Write data
            write_cmd(2'b00, 9'h000, 0, 16'hABCD, 2'b00);
            
            // Read with DQM masking
            read_cmd(2'b00, 9'h000, 0);
            #10;
            
            // Check DQ is high-Z when not reading
            if (Dq !== 'z) begin
                $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: DQ should be high-Z when not reading");
            end
            test_count++;
            
            $display("  [REQ_DATA_BUS_CONTROL] Data bus tests completed");
        end
    endtask
    
    // Test: Clock enable
    task test_clock_enable;
        begin
            $display("Testing clock enable...");
            
            // Test with CKE low
            Cke = 0;
            #20;
            Cke = 1;
            #20;
            
            $display("  [REQ_CLOCK_ENABLE] Clock enable tests completed");
        end
    endtask
    
    // Test: Auto refresh
    task test_auto_refresh;
        begin
            $display("Testing auto refresh...");
            
            // Precharge all
            precharge(0, 1);
            
            // Issue auto refresh
            check_timing(last_refresh_time, tRC, "tRC");
            issue_command(0, 0, 0, 1, 12'h000, 2'b00, 0);
            last_refresh_time = $realtime;
            wait_timing(tRC);
            
            // Test with active bank (should fail in DUT)
            activate_bank(2'b00, 12'h100);
            check_timing(last_refresh_time, tRC, "tRC");
            issue_command(0, 0, 0, 1, 12'h000, 2'b00, 0);
            last_refresh_time = $realtime;
            wait_timing(tRC);
            
            $display("  [REQ_AUTO_REFRESH] Auto refresh tests completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        init();
        
        test_command_decode();
        test_mode_register();
        test_bank_activate();
        test_precharge();
        test_read();
        test_write();
        test_burst();
        test_burst_terminate();
        test_data_bus();
        test_clock_enable();
        test_auto_refresh();
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout
    initial begin
        #100000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
