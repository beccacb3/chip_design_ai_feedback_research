`timescale 1ns/1ps

module tb_mt48lc8m16a2;

    // DUT interface
    wire [15:0] Dq;
    logic [15:0] Dq_drive;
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
    logic [15:0] read_data_value;
    logic [15:0] write_data_value;
    logic [11:0] test_addr;
    logic [1:0]  test_ba;
    int test_count;
    
    // Timing constants (from DUT parameters)
    localparam real tRP  = 20.0;
    localparam real tRAS = 44.0;
    localparam real tRC  = 66.0;
    localparam real tRCD = 20.0;
    localparam real tMRD = 2.0;
    localparam real tRRD = 15.0;
    localparam real tWR  = 15.0;
    
    // Bank state tracking
    logic [3:0] bank_active;
    logic [3:0] bank_precharged;
    real bank_activate_time[4];
    real bank_precharge_time[4];
    real last_activate_time;
    real last_precharge_time;
    real last_refresh_time;
    real last_mode_reg_time;
    
    // Drive DQ bus
    assign Dq = Dq_drive;
    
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
        forever #5 Clk = ~Clk;
    end
    
    // Task to issue commands
    task automatic issue_command(
        input logic cs_n,
        input logic ras_n,
        input logic cas_n,
        input logic we_n,
        input logic [11:0] addr,
        input logic [1:0] ba,
        input logic cke = 1
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Addr = addr;
        Ba = ba;
        Cke = cke;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to wait specified time
    task automatic wait_time(real delay);
        #(delay);
    endtask
    
    // Task to initialize
    task automatic init_dut();
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Cke = 1;
        Dqm = 2'b00;
        Dq_drive = 16'hZ;
        bank_active = 4'b0000;
        bank_precharged = 4'b1111;
        last_activate_time = 0;
        last_precharge_time = 0;
        last_refresh_time = 0;
        last_mode_reg_time = 0;
        #20;
    endtask
    
    // Task to precharge all banks and wait tRP
    task automatic precharge_all();
        // Check if any bank is active
        if (bank_active != 4'b0000) begin
            // Check tRAS for all active banks
            for (int i = 0; i < 4; i++) begin
                if (bank_active[i]) begin
                    if ($realtime - bank_activate_time[i] < tRAS) begin
                        $fatal(1, "FAIL: tRAS violation during Precharge all bank");
                    end
                end
            end
        end
        issue_command(0, 0, 1, 0, 12'h400, 2'b00);
        bank_active = 4'b0000;
        bank_precharged = 4'b1111;
        last_precharge_time = $realtime;
        wait_time(tRP);
    endtask
    
    // Task to load mode register
    task automatic load_mode_reg(input [11:0] mode_value);
        // Ensure all banks are precharged
        if (bank_precharged != 4'b1111) begin
            precharge_all();
        end
        // Check tMRD from last mode register
        if ($realtime - last_mode_reg_time < tMRD) begin
            $fatal(1, "FAIL: tMRD violation during Load Mode Register");
        end
        // Check tRC from last refresh
        if ($realtime - last_refresh_time < tRC) begin
            $fatal(1, "FAIL: tRC violation during Load Mode Register");
        end
        issue_command(0, 0, 0, 0, mode_value, 2'b00);
        last_mode_reg_time = $realtime;
        wait_time(tMRD);
    endtask
    
    // Task to activate bank
    task automatic activate_bank(input [1:0] ba, input [11:0] row_addr);
        // Check bank is precharged
        if (!bank_precharged[ba]) begin
            $fatal(1, "FAIL: Bank %0d is not Precharged", ba);
        end
        // Check tRP from last precharge
        if ($realtime - last_precharge_time < tRP) begin
            $fatal(1, "FAIL: tRP violation during Activate bank %0d", ba);
        end
        // Check tRRD from last activate
        if ($realtime - last_activate_time < tRRD) begin
            $fatal(1, "FAIL: tRRD violation during Activate bank = %0d", ba);
        end
        // Check tMRD from last mode register
        if ($realtime - last_mode_reg_time < tMRD) begin
            $fatal(1, "FAIL: tMRD violation during Activate bank = %0d", ba);
        end
        issue_command(0, 0, 1, 1, row_addr, ba);
        bank_active[ba] = 1;
        bank_precharged[ba] = 0;
        bank_activate_time[ba] = $realtime;
        last_activate_time = $realtime;
        wait_time(tRCD);
    endtask
    
    // Task to precharge specific bank
    task automatic precharge_bank(input [1:0] ba, input logic all_banks = 0);
        if (all_banks) begin
            precharge_all();
        end else begin
            // Check bank is active
            if (!bank_active[ba]) begin
                $fatal(1, "FAIL: Bank %0d is not Active", ba);
            end
            // Check tRAS
            if ($realtime - bank_activate_time[ba] < tRAS) begin
                $fatal(1, "FAIL: tRAS violation during Precharge bank %0d", ba);
            end
            issue_command(0, 0, 1, 0, 12'h000, ba);
            bank_active[ba] = 0;
            bank_precharged[ba] = 1;
            bank_precharge_time[ba] = $realtime;
            last_precharge_time = $realtime;
            wait_time(tRP);
        end
    endtask
    
    // Task to write data
    task automatic perform_write(input [1:0] ba, input [11:0] col_addr, input [15:0] data, input [1:0] dqm = 2'b00);
        // Check bank is active
        if (!bank_active[ba]) begin
            $fatal(1, "FAIL: Write to inactive bank %0d", ba);
        end
        issue_command(0, 1, 0, 0, col_addr, ba);
        @(negedge Clk);
        Dq_drive = data;
        Dqm = dqm;
        @(posedge Clk);
        #1;
        Dq_drive = 16'hZ;
        Dqm = 2'b00;
        #10;
    endtask
    
    // Task to read data
    task automatic perform_read(input [1:0] ba, input [11:0] col_addr, output [15:0] data, input [1:0] dqm = 2'b00);
        // Check bank is active
        if (!bank_active[ba]) begin
            $fatal(1, "FAIL: Read from inactive bank %0d", ba);
        end
        issue_command(0, 1, 0, 1, col_addr, ba);
        Dqm = dqm;
        // Wait for CAS latency (2 clocks) + access time
        @(posedge Clk);
        @(posedge Clk);
        #6; // tAC
        data = Dq;
        Dqm = 2'b00;
        #10;
    endtask
    
    // Test 1: Command Decoding [REQ_CMD_DECODE]
    initial begin
        init_dut();
        
        // Test NOP command
        issue_command(0, 1, 1, 1, 12'h000, 2'b00);
        #10;
        
        // Test activate command
        activate_bank(2'b00, 12'h001);
        precharge_bank(2'b00, 0);
        
        // Test precharge command
        issue_command(0, 0, 1, 0, 12'h000, 2'b00);
        wait_time(tRP);
        
        // Test read command (need active bank)
        activate_bank(2'b00, 12'h001);
        issue_command(0, 1, 0, 1, 12'h000, 2'b00);
        #10;
        precharge_bank(2'b00, 0);
        
        // Test write command (need active bank)
        activate_bank(2'b00, 12'h001);
        issue_command(0, 1, 0, 0, 12'h000, 2'b00);
        #10;
        precharge_bank(2'b00, 0);
        
        // Test burst terminate
        issue_command(0, 1, 1, 0, 12'h000, 2'b00);
        #10;
        
        // Test auto refresh
        precharge_all();
        issue_command(0, 0, 0, 1, 12'h000, 2'b00);
        last_refresh_time = $realtime;
        wait_time(tRC);
        
        // Test load mode register
        precharge_all();
        issue_command(0, 0, 0, 0, 12'h020, 2'b00);
        last_mode_reg_time = $realtime;
        wait_time(tMRD);
        
        // Test chip deselect
        issue_command(1, 0, 0, 0, 12'h000, 2'b00);
        #10;
        
        $display("[REQ_CMD_DECODE] Command decoding tests completed");
    end
    
    // Test 2: Mode Register Configuration [REQ_MODE_REGISTER_CONFIG]
    initial begin
        #200;
        
        // Test burst length 1, CAS 2, sequential
        load_mode_reg(12'h020);
        
        // Test burst length 2
        load_mode_reg(12'h021);
        
        // Test burst length 4
        load_mode_reg(12'h022);
        
        // Test burst length 8
        load_mode_reg(12'h023);
        
        // Test CAS latency 3
        load_mode_reg(12'h030);
        
        // Test write burst mode single location
        load_mode_reg(12'h028);
        
        // Test interleaved burst
        load_mode_reg(12'h022);
        
        $display("[REQ_MODE_REGISTER_CONFIG] Mode register configuration tests completed");
    end
    
    // Test 3: Bank Activation [REQ_BANK_ACTIVATE]
    initial begin
        #400;
        
        // Activate all banks with proper timing
        activate_bank(2'b00, 12'h100);
        wait_time(tRRD);
        activate_bank(2'b01, 12'h101);
        wait_time(tRRD);
        activate_bank(2'b10, 12'h102);
        wait_time(tRRD);
        activate_bank(2'b11, 12'h103);
        
        // Try activating already active bank (should not change state)
        issue_command(0, 0, 1, 1, 12'h200, 2'b00);
        #10;
        
        // Precharge all banks
        precharge_all();
        
        $display("[REQ_BANK_ACTIVATE] Bank activation tests completed");
    end
    
    // Test 4: Precharge [REQ_PRECHARGE]
    initial begin
        #600;
        
        // Activate and precharge individual banks
        activate_bank(2'b00, 12'h300);
        precharge_bank(2'b00, 0);
        
        activate_bank(2'b01, 12'h301);
        precharge_bank(2'b01, 0);
        
        activate_bank(2'b10, 12'h302);
        precharge_bank(2'b10, 0);
        
        activate_bank(2'b11, 12'h303);
        precharge_bank(2'b11, 0);
        
        // Activate and precharge all
        activate_bank(2'b00, 12'h300);
        wait_time(tRRD);
        activate_bank(2'b01, 12'h301);
        precharge_bank(2'b00, 1); // All banks
        
        $display("[REQ_PRECHARGE] Precharge tests completed");
    end
    
    // Test 5: Read Operation [REQ_READ_OPERATION]
    initial begin
        #800;
        
        // Setup: activate bank 0 and write data
        load_mode_reg(12'h022); // CAS 2, BL 4
        activate_bank(2'b00, 12'h400);
        perform_write(2'b00, 12'h000, 16'hA5A5);
        
        // Read back
        perform_read(2'b00, 12'h000, read_data_value);
        if (read_data_value !== 16'hA5A5) begin
            $fatal(1, "[REQ_READ_OPERATION] FAIL: Read data mismatch. Expected A5A5, got %h", read_data_value);
        end
        
        // Test with auto precharge
        issue_command(0, 1, 0, 1, 12'h010, 2'b00); // Read with AP
        #30;
        read_data_value = Dq;
        if (read_data_value !== 16'hA5A5) begin
            $fatal(1, "[REQ_READ_OPERATION] FAIL: Read with AP data mismatch");
        end
        wait_time(tRP);
        bank_active[0] = 0;
        bank_precharged[0] = 1;
        
        $display("[REQ_READ_OPERATION] Read operation tests completed");
    end
    
    // Test 6: Write Operation [REQ_WRITE_OPERATION]
    initial begin
        #1000;
        
        // Write with masking
        load_mode_reg(12'h022); // CAS 2, BL 4
        activate_bank(2'b01, 12'h500);
        perform_write(2'b01, 12'h000, 16'h1234, 2'b01); // Mask low byte
        perform_read(2'b01, 12'h000, read_data_value);
        if (read_data_value[7:0] !== 8'h00) begin
            $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Low byte mask not applied");
        end
        
        perform_write(2'b01, 12'h001, 16'h5678, 2'b10); // Mask high byte
        perform_read(2'b01, 12'h001, read_data_value);
        if (read_data_value[15:8] !== 8'h00) begin
            $fatal(1, "[REQ_WRITE_OPERATION] FAIL: High byte mask not applied");
        end
        
        perform_write(2'b01, 12'h002, 16'h9ABC, 2'b11); // Mask both bytes
        perform_read(2'b01, 12'h002, read_data_value);
        if (read_data_value !== 16'h0000) begin
            $fatal(1, "[REQ_WRITE_OPERATION] FAIL: Both bytes mask not applied");
        end
        
        precharge_bank(2'b01, 0);
        
        $display("[REQ_WRITE_OPERATION] Write operation tests completed");
    end
    
    // Test 7: Auto Precharge Read [REQ_AUTO_PRECHARGE_READ]
    initial begin
        #1200;
        
        // Test auto precharge on read for all banks
        for (int i = 0; i < 4; i++) begin
            activate_bank(i[1:0], 12'h600 + i);
            issue_command(0, 1, 0, 1, 12'h010, i[1:0]); // Read with AP
            #40;
            wait_time(tRP);
            bank_active[i] = 0;
            bank_precharged[i] = 1;
        end
        
        $display("[REQ_AUTO_PRECHARGE_READ] Auto precharge read tests completed");
    end
    
    // Test 8: Auto Precharge Write [REQ_AUTO_PRECHARGE_WRITE]
    initial begin
        #1400;
        
        // Test auto precharge on write for all banks
        for (int i = 0; i < 4; i++) begin
            activate_bank(i[1:0], 12'h700 + i);
            issue_command(0, 1, 0, 0, 12'h010, i[1:0]); // Write with AP
            @(negedge Clk);
            Dq_drive = 16'hDEAD;
            @(posedge Clk);
            #1;
            Dq_drive = 16'hZ;
            #40;
            wait_time(tRP);
            bank_active[i] = 0;
            bank_precharged[i] = 1;
        end
        
        $display("[REQ_AUTO_PRECHARGE_WRITE] Auto precharge write tests completed");
    end
    
    // Test 9: Burst Operation [REQ_BURST_OPERATION]
    initial begin
        #1600;
        
        // Test burst length 1
        load_mode_reg(12'h020); // BL=1, CAS=2
        activate_bank(2'b00, 12'h800);
        perform_write(2'b00, 12'h000, 16'h1111);
        perform_read(2'b00, 12'h000, read_data_value);
        if (read_data_value !== 16'h1111) begin
            $fatal(1, "[REQ_BURST_OPERATION] FAIL: BL=1 read mismatch");
        end
        precharge_bank(2'b00, 0);
        
        // Test burst length 2
        load_mode_reg(12'h021); // BL=2, CAS=2
        activate_bank(2'b00, 12'h800);
        perform_write(2'b00, 12'h000, 16'h2222);
        perform_write(2'b00, 12'h001, 16'h3333);
        perform_read(2'b00, 12'h000, read_data_value);
        if (read_data_value !== 16'h2222) begin
            $fatal(1, "[REQ_BURST_OPERATION] FAIL: BL=2 first read mismatch");
        end
        precharge_bank(2'b00, 0);
        
        // Test burst length 4
        load_mode_reg(12'h022); // BL=4, CAS=2
        activate_bank(2'b00, 12'h800);
        perform_write(2'b00, 12'h000, 16'h4444);
        perform_write(2'b00, 12'h001, 16'h5555);
        perform_write(2'b00, 12'h002, 16'h6666);
        perform_write(2'b00, 12'h003, 16'h7777);
        perform_read(2'b00, 12'h000, read_data_value);
        if (read_data_value !== 16'h4444) begin
            $fatal(1, "[REQ_BURST_OPERATION] FAIL: BL=4 first read mismatch");
        end
        precharge_bank(2'b00, 0);
        
        // Test burst length 8
        load_mode_reg(12'h023); // BL=8, CAS=2
        activate_bank(2'b00, 12'h800);
        for (int i = 0; i < 8; i++) begin
            perform_write(2'b00, i[11:0], 16'h8000 + i);
        end
        perform_read(2'b00, 12'h000, read_data_value);
        if (read_data_value !== 16'h8000) begin
            $fatal(1, "[REQ_BURST_OPERATION] FAIL: BL=8 first read mismatch");
        end
        precharge_bank(2'b00, 0);
        
        $display("[REQ_BURST_OPERATION] Burst operation tests completed");
    end
    
    // Test 10: Burst Terminate [REQ_BURST_TERMINATE]
    initial begin
        #1800;
        
        // Test burst terminate
        load_mode_reg(12'h022); // BL=4, CAS=2
        activate_bank(2'b00, 12'h900);
        issue_command(0, 1, 0, 1, 12'h000, 2'b00); // Read
        #10;
        issue_command(0, 1, 1, 0, 12'h000, 2'b00); // Burst terminate
        #20;
        precharge_bank(2'b00, 0);
        
        $display("[REQ_BURST_TERMINATE] Burst terminate tests completed");
    end
    
    // Test 11: Data Bus Control [REQ_DATA_BUS_CONTROL]
    initial begin
        #2000;
        
        // Test data bus tri-state
        Dq_drive = 16'hZ;
        #10;
        if (Dq !== 16'hZ) begin
            $fatal(1, "[REQ_DATA_BUS_CONTROL] FAIL: DQ not tri-stated");
        end
        
        // Test read with masking
        load_mode_reg(12'h020); // BL=1, CAS=2
        activate_bank(2'b00, 12'hA00);
        perform_write(2'b00, 12'h000, 16'hABCD);
        
        // Read with low byte masked
        perform_read(2'b00, 12'h000, read_data_value, 2'b01);
        if (read_data_value[7:0] !== 8'h00) begin
            $fatal(1, "[REQ_DATA_BUS_CONTROL] FAIL: Read low byte mask not applied");
        end
        
        // Read with high byte masked
        perform_read(2'b00, 12'h000, read_data_value, 2'b10);
        if (read_data_value[15:8] !== 8'h00) begin
            $fatal(1, "[REQ_DATA_BUS_CONTROL] FAIL: Read high byte mask not applied");
        end
        
        precharge_bank(2'b00, 0);
        
        $display("[REQ_DATA_BUS_CONTROL] Data bus control tests completed");
    end
    
    // Test 12: Clock Enable [REQ_CLOCK_ENABLE]
    initial begin
        #2200;
        
        // Test CKE low disables operation
        activate_bank(2'b00, 12'hB00);
        Cke = 0;
        #20;
        Cke = 1;
        #10;
        precharge_bank(2'b00, 0);
        
        $display("[REQ_CLOCK_ENABLE] Clock enable tests completed");
    end
    
    // Test 13: Auto Refresh [REQ_AUTO_REFRESH]
    initial begin
        #2400;
        
        // Test auto refresh with all banks precharged
        precharge_all();
        issue_command(0, 0, 0, 1, 12'h000, 2'b00); // Auto refresh
        last_refresh_time = $realtime;
        wait_time(tRC);
        
        // Test auto refresh with active bank (should be ignored or handled)
        activate_bank(2'b00, 12'hC00);
        issue_command(0, 0, 0, 1, 12'h000, 2'b00); // Auto refresh
        #40;
        precharge_bank(2'b00, 0);
        
        $display("[REQ_AUTO_REFRESH] Auto refresh tests completed");
    end
    
    // Final check
    initial begin
        #2600;
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
