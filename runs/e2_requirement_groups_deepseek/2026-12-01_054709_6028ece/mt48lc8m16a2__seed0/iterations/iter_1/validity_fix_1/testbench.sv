`timescale 1ns/1ps

module tb_mt48lc8m16a2;

    // Parameters
    parameter addr_bits = 12;
    parameter data_bits = 16;
    parameter col_bits  = 9;
    parameter mem_sizes = 2097151;
    
    // DUT signals
    wire [data_bits-1:0] Dq;
    logic [data_bits-1:0] Dq_drive;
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
    
    // Drive DQ bus
    assign Dq = Dq_drive;
    
    // Task to initialize signals
    task initialize_signals;
        begin
            Addr = 0;
            Ba = 0;
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Dqm = 2'b00;
            Dq_drive = 16'hZ;
        end
    endtask
    
    // Task to issue NOP
    task issue_nop;
        begin
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue activate command
    task issue_activate(input [1:0] bank, input [addr_bits-1:0] row);
        begin
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 0;
            Cas_n = 1;
            We_n = 1;
            Ba = bank;
            Addr = row;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue precharge command
    task issue_precharge(input [1:0] bank, input logic all_banks);
        begin
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 0;
            Cas_n = 1;
            We_n = 0;
            Ba = bank;
            Addr = {11'b0, all_banks}; // A10 = all_banks
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue read command
    task issue_read(input [1:0] bank, input [addr_bits-1:0] col, input logic auto_pre);
        begin
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 1;
            Cas_n = 0;
            We_n = 1;
            Ba = bank;
            Addr = {col[8:0], 2'b0, auto_pre}; // A10 = auto_pre
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue write command
    task issue_write(input [1:0] bank, input [addr_bits-1:0] col, input logic auto_pre, input [data_bits-1:0] data);
        begin
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 1;
            Cas_n = 0;
            We_n = 0;
            Ba = bank;
            Addr = {col[8:0], 2'b0, auto_pre};
            Dq_drive = data;
            @(posedge Clk);
            #1;
            Dq_drive = 16'hZ;
        end
    endtask
    
    // Task to issue load mode register
    task issue_load_mode_reg(input [addr_bits-1:0] mode);
        begin
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 0;
            Cas_n = 0;
            We_n = 0;
            Ba = 2'b00;
            Addr = mode;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue auto refresh
    task issue_auto_refresh;
        begin
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 0;
            Cas_n = 0;
            We_n = 1;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue burst terminate
    task issue_burst_terminate;
        begin
            @(negedge Clk);
            Cs_n = 0;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for specific time
    task wait_time(input real time_val);
        begin
            #(time_val);
        end
    endtask
    
    // Test: Command Decoding [REQ_CMD_DECODE]
    task test_command_decode;
        begin
            $display("Testing command decoding [REQ_CMD_DECODE]");
            
            // Test NOP - should not change state
            initialize_signals();
            issue_nop;
            // Verify no bank activated
            if (dut.Act_b0 || dut.Act_b1 || dut.Act_b2 || dut.Act_b3) 
                $fatal(1, "FAIL [REQ_CMD_DECODE]: NOP command changed bank state");
            
            // Test activate
            initialize_signals();
            issue_activate(2'b00, 12'h123);
            #1;
            if (!dut.Act_b0) $fatal(1, "FAIL [REQ_CMD_DECODE]: Activate command not decoded correctly");
            
            // Test precharge
            issue_precharge(2'b00, 0);
            #1;
            if (dut.Act_b0) $fatal(1, "FAIL [REQ_CMD_DECODE]: Precharge command not decoded correctly");
            
            // Test read (verify via data output)
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100000); // CAS 3, BL 1
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hABCD);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'hABCD) $fatal(1, "FAIL [REQ_CMD_DECODE]: Read command not decoded correctly");
            
            // Test write (verify via read back)
            issue_write(2'b00, 9'h001, 0, 16'h1234);
            wait_time(20);
            issue_read(2'b00, 9'h001, 0);
            wait_time(30);
            if (Dq !== 16'h1234) $fatal(1, "FAIL [REQ_CMD_DECODE]: Write command not decoded correctly");
            
            // Test burst terminate
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100010); // CAS 3, BL 4
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            for (int i = 0; i < 4; i++) begin
                issue_write(2'b00, i, 0, 16'h2000 + i);
                wait_time(20);
            end
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            issue_burst_terminate;
            wait_time(20);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_CMD_DECODE]: Burst terminate command not decoded correctly");
            
            // Test load mode register
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010000);
            #1;
            if (dut.Mode_reg !== 12'b000000010000) $fatal(1, "FAIL [REQ_CMD_DECODE]: Load mode register command not decoded correctly");
            
            // Test auto refresh
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_auto_refresh;
            wait_time(20);
            // Should not cause errors
            
            // Test chip deselect
            initialize_signals();
            @(negedge Clk);
            Cs_n = 1; Ras_n = 0; Cas_n = 0; We_n = 0;
            @(posedge Clk);
            #1;
            if (dut.Act_b0 || dut.Act_b1 || dut.Act_b2 || dut.Act_b3) 
                $fatal(1, "FAIL [REQ_CMD_DECODE]: Chip deselect not handled correctly");
            
            $display("PASS [REQ_CMD_DECODE]: All command decoding tests passed");
        end
    endtask
    
    // Test: Mode Register Configuration [REQ_MODE_REGISTER_CONFIG]
    task test_mode_register;
        begin
            $display("Testing mode register configuration [REQ_MODE_REGISTER_CONFIG]");
            
            // Test load mode register with all banks precharged
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            
            // Load mode register: burst length 1, CAS latency 2, sequential
            issue_load_mode_reg(12'b000000010000);
            #1;
            if (dut.Mode_reg !== 12'b000000010000) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Mode register not loaded correctly");
            
            // Verify burst length 1 via read behavior
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hAAAA);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            if (Dq !== 16'hAAAA) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Burst length 1 not configured");
            wait_time(10);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Burst length 1 should terminate after 1 data");
            
            // Test burst length 2
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010001);
            #1;
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hBBBB);
            wait_time(20);
            issue_write(2'b00, 9'h001, 0, 16'hCCCC);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            if (Dq !== 16'hBBBB) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Burst length 2 data 0 mismatch");
            wait_time(20);
            if (Dq !== 16'hCCCC) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Burst length 2 data 1 mismatch");
            
            // Test burst length 4
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010010);
            #1;
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            for (int i = 0; i < 4; i++) begin
                issue_write(2'b00, i, 0, 16'h1000 + i);
                wait_time(20);
            end
            issue_read(2'b00, 9'h000, 0);
            for (int i = 0; i < 4; i++) begin
                wait_time(20);
                if (Dq !== (16'h1000 + i)) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Burst length 4 data %0d mismatch", i);
            end
            
            // Test burst length 8
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010011);
            #1;
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            for (int i = 0; i < 8; i++) begin
                issue_write(2'b00, i, 0, 16'h2000 + i);
                wait_time(20);
            end
            issue_read(2'b00, 9'h000, 0);
            for (int i = 0; i < 8; i++) begin
                wait_time(20);
                if (Dq !== (16'h2000 + i)) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Burst length 8 data %0d mismatch", i);
            end
            
            // Test CAS latency 2
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010000); // CAS 2, BL 1
            #1;
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h1234);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(15); // Should appear after ~2 clocks (20ns)
            if (Dq !== 16'h1234) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: CAS latency 2 not configured");
            
            // Test CAS latency 3
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100000); // CAS 3, BL 1
            #1;
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h5678);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(25); // Should appear after ~3 clocks (30ns)
            if (Dq !== 16'h5678) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: CAS latency 3 not configured");
            
            // Test write burst mode single location
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010000 | (1 << 9)); // WBL=1
            #1;
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hABCD);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            if (Dq !== 16'hABCD) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Write burst mode single location not configured");
            
            // Test sequential burst
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010010); // BL=4, sequential
            #1;
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            for (int i = 0; i < 4; i++) begin
                issue_write(2'b00, i, 0, 16'h3000 + i);
                wait_time(20);
            end
            issue_read(2'b00, 9'h000, 0);
            for (int i = 0; i < 4; i++) begin
                wait_time(20);
                if (Dq !== (16'h3000 + i)) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Sequential burst data %0d mismatch", i);
            end
            
            // Test interleaved burst
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010010 | (1 << 3)); // BL=4, interleaved
            #1;
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            for (int i = 0; i < 4; i++) begin
                issue_write(2'b00, i, 0, 16'h4000 + i);
                wait_time(20);
            end
            issue_read(2'b00, 9'h000, 0);
            for (int i = 0; i < 4; i++) begin
                wait_time(20);
                if (Dq !== (16'h4000 + i)) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Interleaved burst data %0d mismatch", i);
            end
            
            // Test write burst mode programmed length
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010010); // WBL=0 (programmed)
            #1;
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h1111);
            wait_time(20);
            issue_write(2'b00, 9'h001, 0, 16'h2222);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            if (Dq !== 16'h1111) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Write burst mode programmed length data 0 mismatch");
            wait_time(20);
            if (Dq !== 16'h2222) $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Write burst mode programmed length data 1 mismatch");
            
            $display("PASS [REQ_MODE_REGISTER_CONFIG]: All mode register tests passed");
        end
    endtask
    
    // Test: Bank Activate [REQ_BANK_ACTIVATE]
    task test_bank_activate;
        begin
            $display("Testing bank activation [REQ_BANK_ACTIVATE]");
            
            // Test activate bank 0
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b00, 12'h123);
            #1;
            if (!dut.Act_b0) $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank 0 not activated");
            if (dut.B0_row_addr !== 12'h123) $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank 0 row address not latched");
            
            // Test activate bank 1
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b01, 12'h456);
            #1;
            if (!dut.Act_b1) $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank 1 not activated");
            if (dut.B1_row_addr !== 12'h456) $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank 1 row address not latched");
            
            // Test activate bank 2
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b10, 12'h789);
            #1;
            if (!dut.Act_b2) $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank 2 not activated");
            if (dut.B2_row_addr !== 12'h789) $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank 2 row address not latched");
            
            // Test activate bank 3
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b11, 12'hABC);
            #1;
            if (!dut.Act_b3) $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank 3 not activated");
            if (dut.B3_row_addr !== 12'hABC) $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank 3 row address not latched");
            
            // Test activate already active bank 0
            issue_activate(2'b00, 12'h111);
            #1;
            if (dut.B0_row_addr !== 12'h123) $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank 0 should not be re-activated");
            
            $display("PASS [REQ_BANK_ACTIVATE]: All bank activation tests passed");
        end
    endtask
    
    // Test: Precharge [REQ_PRECHARGE]
    task test_precharge;
        begin
            $display("Testing precharge [REQ_PRECHARGE]");
            
            // Test precharge all banks
            initialize_signals();
            issue_activate(2'b00, 12'h123);
            issue_activate(2'b01, 12'h456);
            issue_precharge(2'b00, 1);
            #1;
            if (dut.Act_b0) $fatal(1, "FAIL [REQ_PRECHARGE]: Bank 0 not precharged");
            if (dut.Act_b1) $fatal(1, "FAIL [REQ_PRECHARGE]: Bank 1 not precharged");
            
            // Test precharge bank 0
            initialize_signals();
            issue_activate(2'b00, 12'h123);
            issue_precharge(2'b00, 0);
            #1;
            if (dut.Act_b0) $fatal(1, "FAIL [REQ_PRECHARGE]: Bank 0 not precharged");
            
            // Test precharge bank 1
            initialize_signals();
            issue_activate(2'b01, 12'h456);
            issue_precharge(2'b01, 0);
            #1;
            if (dut.Act_b1) $fatal(1, "FAIL [REQ_PRECHARGE]: Bank 1 not precharged");
            
            // Test precharge bank 2
            initialize_signals();
            issue_activate(2'b10, 12'h789);
            issue_precharge(2'b10, 0);
            #1;
            if (dut.Act_b2) $fatal(1, "FAIL [REQ_PRECHARGE]: Bank 2 not precharged");
            
            // Test precharge bank 3
            initialize_signals();
            issue_activate(2'b11, 12'hABC);
            issue_precharge(2'b11, 0);
            #1;
            if (dut.Act_b3) $fatal(1, "FAIL [REQ_PRECHARGE]: Bank 3 not precharged");
            
            // Test precharge active bank 0
            initialize_signals();
            issue_activate(2'b00, 12'h123);
            issue_precharge(2'b00, 0);
            #1;
            if (dut.Act_b0) $fatal(1, "FAIL [REQ_PRECHARGE]: Active bank 0 not precharged");
            
            // Test precharge all with active bank
            initialize_signals();
            issue_activate(2'b00, 12'h123);
            issue_precharge(2'b00, 1);
            #1;
            if (dut.Act_b0) $fatal(1, "FAIL [REQ_PRECHARGE]: All banks precharge failed");
            
            $display("PASS [REQ_PRECHARGE]: All precharge tests passed");
        end
    endtask
    
    // Test: Read Operation [REQ_READ_OPERATION]
    task test_read_operation;
        begin
            $display("Testing read operation [REQ_READ_OPERATION]");
            
            // Setup: Configure mode register for CAS latency 3, burst length 1
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100000); // CAS 3, BL 1
            wait_time(2);
            
            // Test read bank 0
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hABCD);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'hABCD) $fatal(1, "FAIL [REQ_READ_OPERATION]: Read bank 0 mismatch with CAS 3");
            
            // Test read bank 1
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b01, 12'h000);
            wait_time(20);
            issue_write(2'b01, 9'h000, 0, 16'h1234);
            wait_time(20);
            issue_read(2'b01, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'h1234) $fatal(1, "FAIL [REQ_READ_OPERATION]: Read bank 1 mismatch");
            
            // Test read bank 2
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b10, 12'h000);
            wait_time(20);
            issue_write(2'b10, 9'h000, 0, 16'h5678);
            wait_time(20);
            issue_read(2'b10, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'h5678) $fatal(1, "FAIL [REQ_READ_OPERATION]: Read bank 2 mismatch");
            
            // Test read bank 3
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b11, 12'h000);
            wait_time(20);
            issue_write(2'b11, 9'h000, 0, 16'h9ABC);
            wait_time(20);
            issue_read(2'b11, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'h9ABC) $fatal(1, "FAIL [REQ_READ_OPERATION]: Read bank 3 mismatch");
            
            // Test read with auto precharge
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hDEF0);
            wait_time(20);
            issue_read(2'b00, 9'h000, 1);
            wait_time(30);
            if (Dq !== 16'hDEF0) $fatal(1, "FAIL [REQ_READ_OPERATION]: Read with auto precharge mismatch");
            
            // Test read without auto precharge
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h1357);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'h1357) $fatal(1, "FAIL [REQ_READ_OPERATION]: Read without auto precharge mismatch");
            if (!dut.Act_b0) $fatal(1, "FAIL [REQ_READ_OPERATION]: Bank should remain active without auto precharge");
            
            $display("PASS [REQ_READ_OPERATION]: All read operation tests passed");
        end
    endtask
    
    // Test: Write Operation [REQ_WRITE_OPERATION]
    task test_write_operation;
        begin
            $display("Testing write operation [REQ_WRITE_OPERATION]");
            
            // Setup
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100000); // CAS 3, BL 1
            wait_time(2);
            
            // Test write bank 0
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hDEAD);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'hDEAD) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Write bank 0 verification failed");
            
            // Test write bank 1
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b01, 12'h000);
            wait_time(20);
            issue_write(2'b01, 9'h000, 0, 16'hBEEF);
            wait_time(20);
            issue_read(2'b01, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'hBEEF) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Write bank 1 verification failed");
            
            // Test write bank 2
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b10, 12'h000);
            wait_time(20);
            issue_write(2'b10, 9'h000, 0, 16'hCAFE);
            wait_time(20);
            issue_read(2'b10, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'hCAFE) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Write bank 2 verification failed");
            
            // Test write bank 3
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b11, 12'h000);
            wait_time(20);
            issue_write(2'b11, 9'h000, 0, 16'h1234);
            wait_time(20);
            issue_read(2'b11, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'h1234) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Write bank 3 verification failed");
            
            // Test write with auto precharge
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 1, 16'h5678);
            wait_time(50);
            if (dut.Act_b0) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Write with auto precharge should precharge bank");
            
            // Test write without auto precharge
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h9ABC);
            wait_time(20);
            if (!dut.Act_b0) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Write without auto precharge should keep bank active");
            
            // Test write unmasked
            issue_write(2'b00, 9'h001, 0, 16'hABCD);
            wait_time(20);
            issue_read(2'b00, 9'h001, 0);
            wait_time(30);
            if (Dq !== 16'hABCD) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Unmasked write verification failed");
            
            // Test write low byte masked
            issue_write(2'b00, 9'h002, 0, 16'h1234);
            wait_time(20);
            Dqm = 2'b01;
            issue_write(2'b00, 9'h002, 0, 16'hFFFF);
            wait_time(20);
            Dqm = 2'b00;
            issue_read(2'b00, 9'h002, 0);
            wait_time(30);
            if (Dq[15:8] !== 8'h12) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Low byte masking failed - high byte should be preserved");
            if (Dq[7:0] !== 8'hFF) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Low byte masking failed - low byte should be written");
            
            // Test write high byte masked
            issue_write(2'b00, 9'h003, 0, 16'h5678);
            wait_time(20);
            Dqm = 2'b10;
            issue_write(2'b00, 9'h003, 0, 16'hFFFF);
            wait_time(20);
            Dqm = 2'b00;
            issue_read(2'b00, 9'h003, 0);
            wait_time(30);
            if (Dq[15:8] !== 8'hFF) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: High byte masking failed - high byte should be written");
            if (Dq[7:0] !== 8'h78) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: High byte masking failed - low byte should be preserved");
            
            // Test write both bytes masked
            issue_write(2'b00, 9'h004, 0, 16'hABCD);
            wait_time(20);
            Dqm = 2'b11;
            issue_write(2'b00, 9'h004, 0, 16'hFFFF);
            wait_time(20);
            Dqm = 2'b00;
            issue_read(2'b00, 9'h004, 0);
            wait_time(30);
            if (Dq !== 16'hABCD) $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Both bytes masked should not write");
            
            $display("PASS [REQ_WRITE_OPERATION]: All write operation tests passed");
        end
    endtask
    
    // Test: Auto Precharge Read [REQ_AUTO_PRECHARGE_READ]
    task test_auto_precharge_read;
        begin
            $display("Testing auto precharge read [REQ_AUTO_PRECHARGE_READ]");
            
            // Setup
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100000); // CAS 3, BL 1
            wait_time(2);
            
            // Test read auto precharge bank 0
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h1111);
            wait_time(20);
            issue_read(2'b00, 9'h000, 1);
            wait_time(50);
            if (dut.Act_b0) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Bank 0 not auto precharged after read");
            if (dut.Auto_precharge[0]) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Auto precharge flag not cleared for bank 0");
            
            // Test read auto precharge bank 1
            issue_activate(2'b01, 12'h000);
            wait_time(20);
            issue_write(2'b01, 9'h000, 0, 16'h2222);
            wait_time(20);
            issue_read(2'b01, 9'h000, 1);
            wait_time(50);
            if (dut.Act_b1) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Bank 1 not auto precharged after read");
            if (dut.Auto_precharge[1]) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Auto precharge flag not cleared for bank 1");
            
            // Test read auto precharge bank 2
            issue_activate(2'b10, 12'h000);
            wait_time(20);
            issue_write(2'b10, 9'h000, 0, 16'h3333);
            wait_time(20);
            issue_read(2'b10, 9'h000, 1);
            wait_time(50);
            if (dut.Act_b2) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Bank 2 not auto precharged after read");
            if (dut.Auto_precharge[2]) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Auto precharge flag not cleared for bank 2");
            
            // Test read auto precharge bank 3
            issue_activate(2'b11, 12'h000);
            wait_time(20);
            issue_write(2'b11, 9'h000, 0, 16'h4444);
            wait_time(20);
            issue_read(2'b11, 9'h000, 1);
            wait_time(50);
            if (dut.Act_b3) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Bank 3 not auto precharged after read");
            if (dut.Auto_precharge[3]) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Auto precharge flag not cleared for bank 3");
            
            $display("PASS [REQ_AUTO_PRECHARGE_READ]: All auto precharge read tests passed");
        end
    endtask
    
    // Test: Auto Precharge Write [REQ_AUTO_PRECHARGE_WRITE]
    task test_auto_precharge_write;
        begin
            $display("Testing auto precharge write [REQ_AUTO_PRECHARGE_WRITE]");
            
            // Setup
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100000); // CAS 3, BL 1
            wait_time(2);
            
            // Test write auto precharge bank 0
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 1, 16'h3333);
            wait_time(50);
            if (dut.Act_b0) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_WRITE]: Bank 0 not auto precharged after write");
            if (dut.Auto_precharge[0]) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_WRITE]: Auto precharge flag not cleared for bank 0");
            
            // Test write auto precharge bank 1
            issue_activate(2'b01, 12'h000);
            wait_time(20);
            issue_write(2'b01, 9'h000, 1, 16'h4444);
            wait_time(50);
            if (dut.Act_b1) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_WRITE]: Bank 1 not auto precharged after write");
            if (dut.Auto_precharge[1]) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_WRITE]: Auto precharge flag not cleared for bank 1");
            
            // Test write auto precharge bank 2
            issue_activate(2'b10, 12'h000);
            wait_time(20);
            issue_write(2'b10, 9'h000, 1, 16'h5555);
            wait_time(50);
            if (dut.Act_b2) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_WRITE]: Bank 2 not auto precharged after write");
            if (dut.Auto_precharge[2]) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_WRITE]: Auto precharge flag not cleared for bank 2");
            
            // Test write auto precharge bank 3
            issue_activate(2'b11, 12'h000);
            wait_time(20);
            issue_write(2'b11, 9'h000, 1, 16'h6666);
            wait_time(50);
            if (dut.Act_b3) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_WRITE]: Bank 3 not auto precharged after write");
            if (dut.Auto_precharge[3]) $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_WRITE]: Auto precharge flag not cleared for bank 3");
            
            $display("PASS [REQ_AUTO_PRECHARGE_WRITE]: All auto precharge write tests passed");
        end
    endtask
    
    // Test: Burst Operation [REQ_BURST_OPERATION]
    task test_burst_operation;
        begin
            $display("Testing burst operation [REQ_BURST_OPERATION]");
            
            // Test sequential burst with BL=4
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010010); // CAS 2, BL 4, sequential
            wait_time(2);
            
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            
            // Write burst
            for (int i = 0; i < 4; i++) begin
                issue_write(2'b00, i, 0, 16'h0001 + i);
                wait_time(20);
            end
            
            // Read burst
            issue_read(2'b00, 9'h000, 0);
            for (int i = 0; i < 4; i++) begin
                wait_time(20);
                if (Dq !== (16'h0001 + i)) $fatal(1, "FAIL [REQ_BURST_OPERATION]: Sequential burst read data %0d mismatch", i);
            end
            
            // Test interleaved burst with BL=4
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010010 | (1 << 3)); // CAS 2, BL 4, interleaved
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            
            for (int i = 0; i < 4; i++) begin
                issue_write(2'b00, i, 0, 16'h1000 + i);
                wait_time(20);
            end
            
            issue_read(2'b00, 9'h000, 0);
            for (int i = 0; i < 4; i++) begin
                wait_time(20);
                if (Dq !== (16'h1000 + i)) $fatal(1, "FAIL [REQ_BURST_OPERATION]: Interleaved burst read data %0d mismatch", i);
            end
            
            // Test burst length 1
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010000); // CAS 2, BL 1
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hAAAA);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            if (Dq !== 16'hAAAA) $fatal(1, "FAIL [REQ_BURST_OPERATION]: BL=1 read mismatch");
            wait_time(10);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_BURST_OPERATION]: BL=1 should terminate after 1 data");
            
            // Test burst length 2
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010001); // CAS 2, BL 2
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hBBBB);
            wait_time(20);
            issue_write(2'b00, 9'h001, 0, 16'hCCCC);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            if (Dq !== 16'hBBBB) $fatal(1, "FAIL [REQ_BURST_OPERATION]: BL=2 read data 0 mismatch");
            wait_time(20);
            if (Dq !== 16'hCCCC) $fatal(1, "FAIL [REQ_BURST_OPERATION]: BL=2 read data 1 mismatch");
            wait_time(10);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_BURST_OPERATION]: BL=2 should terminate after 2 data");
            
            // Test burst length 8
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010011); // CAS 2, BL 8
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            for (int i = 0; i < 8; i++) begin
                issue_write(2'b00, i, 0, 16'h2000 + i);
                wait_time(20);
            end
            issue_read(2'b00, 9'h000, 0);
            for (int i = 0; i < 8; i++) begin
                wait_time(20);
                if (Dq !== (16'h2000 + i)) $fatal(1, "FAIL [REQ_BURST_OPERATION]: BL=8 read data %0d mismatch", i);
            end
            wait_time(10);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_BURST_OPERATION]: BL=8 should terminate after 8 data");
            
            // Test sequential write burst
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010010); // CAS 2, BL 4, sequential
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h3000);
            wait_time(20);
            issue_write(2'b00, 9'h001, 0, 16'h3001);
            wait_time(20);
            issue_write(2'b00, 9'h002, 0, 16'h3002);
            wait_time(20);
            issue_write(2'b00, 9'h003, 0, 16'h3003);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            for (int i = 0; i < 4; i++) begin
                wait_time(20);
                if (Dq !== (16'h3000 + i)) $fatal(1, "FAIL [REQ_BURST_OPERATION]: Sequential write burst read data %0d mismatch", i);
            end
            
            // Test interleaved write burst
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010010 | (1 << 3)); // CAS 2, BL 4, interleaved
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h4000);
            wait_time(20);
            issue_write(2'b00, 9'h001, 0, 16'h4001);
            wait_time(20);
            issue_write(2'b00, 9'h002, 0, 16'h4002);
            wait_time(20);
            issue_write(2'b00, 9'h003, 0, 16'h4003);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            for (int i = 0; i < 4; i++) begin
                wait_time(20);
                if (Dq !== (16'h4000 + i)) $fatal(1, "FAIL [REQ_BURST_OPERATION]: Interleaved write burst read data %0d mismatch", i);
            end
            
            $display("PASS [REQ_BURST_OPERATION]: All burst operation tests passed");
        end
    endtask
    
    // Test: Burst Terminate [REQ_BURST_TERMINATE]
    task test_burst_terminate;
        begin
            $display("Testing burst terminate [REQ_BURST_TERMINATE]");
            
            // Test with CAS latency 3
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100010); // CAS 3, BL 4
            wait_time(2);
            
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            
            // Write data
            for (int i = 0; i < 4; i++) begin
                issue_write(2'b00, i, 0, 16'h2000 + i);
                wait_time(20);
            end
            
            // Start read burst
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            if (Dq !== 16'h2000) $fatal(1, "FAIL [REQ_BURST_TERMINATE]: First read data mismatch with CAS 3");
            
            // Terminate burst
            issue_burst_terminate;
            wait_time(20);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_BURST_TERMINATE]: DQ not tri-stated after burst terminate with CAS 3");
            
            // Test with CAS latency 2
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000010010); // CAS 2, BL 4
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            for (int i = 0; i < 4; i++) begin
                issue_write(2'b00, i, 0, 16'h3000 + i);
                wait_time(20);
            end
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            if (Dq !== 16'h3000) $fatal(1, "FAIL [REQ_BURST_TERMINATE]: First read data mismatch with CAS 2");
            issue_burst_terminate;
            wait_time(20);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_BURST_TERMINATE]: DQ not tri-stated after burst terminate with CAS 2");
            
            // Test terminate active read
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100010); // CAS 3, BL 4
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            for (int i = 0; i < 4; i++) begin
                issue_write(2'b00, i, 0, 16'h4000 + i);
                wait_time(20);
            end
            issue_read(2'b00, 9'h000, 0);
            wait_time(20);
            issue_burst_terminate;
            wait_time(20);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_BURST_TERMINATE]: Terminate active read failed");
            
            // Test terminate active write
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100010); // CAS 3, BL 4
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h5000);
            wait_time(20);
            issue_burst_terminate;
            wait_time(20);
            // Write burst should be terminated - verify by reading
            issue_read(2'b00, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'h5000) $fatal(1, "FAIL [REQ_BURST_TERMINATE]: Terminate active write failed");
            
            $display("PASS [REQ_BURST_TERMINATE]: All burst terminate tests passed");
        end
    endtask
    
    // Test: Data Bus Control [REQ_DATA_BUS_CONTROL]
    task test_data_bus_control;
        begin
            $display("Testing data bus control [REQ_DATA_BUS_CONTROL]");
            
            // Setup
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100000); // CAS 3, BL 1
            wait_time(2);
            
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h1234);
            wait_time(20);
            
            // Test read output enabled
            issue_read(2'b00, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'h1234) $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: Read output not enabled");
            
            // Test output disabled (driver released)
            wait_time(10);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: DQ not tri-stated after read");
            
            // Test read unmasked
            issue_write(2'b00, 9'h001, 0, 16'h5678);
            wait_time(20);
            issue_read(2'b00, 9'h001, 0);
            wait_time(30);
            if (Dq !== 16'h5678) $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: Unmasked read mismatch");
            
            // Test read low byte masked
            issue_write(2'b00, 9'h002, 0, 16'h9ABC);
            wait_time(20);
            Dqm = 2'b01;
            issue_read(2'b00, 9'h002, 0);
            wait_time(30);
            if (Dq[15:8] !== 8'h9A) $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: Low byte masked read - high byte mismatch");
            if (Dq[7:0] !== 8'hZ) $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: Low byte masked read - low byte should be high-Z");
            Dqm = 2'b00;
            
            // Test read high byte masked
            issue_write(2'b00, 9'h003, 0, 16'hDEF0);
            wait_time(20);
            Dqm = 2'b10;
            issue_read(2'b00, 9'h003, 0);
            wait_time(30);
            if (Dq[15:8] !== 8'hZ) $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: High byte masked read - high byte should be high-Z");
            if (Dq[7:0] !== 8'hF0) $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: High byte masked read - low byte mismatch");
            Dqm = 2'b00;
            
            // Test read both bytes masked
            issue_write(2'b00, 9'h004, 0, 16'h1357);
            wait_time(20);
            Dqm = 2'b11;
            issue_read(2'b00, 9'h004, 0);
            wait_time(30);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: Both bytes masked read should be high-Z");
            Dqm = 2'b00;
            
            $display("PASS [REQ_DATA_BUS_CONTROL]: All data bus control tests passed");
        end
    endtask
    
    // Test: Clock Enable [REQ_CLOCK_ENABLE]
    task test_clock_enable;
        begin
            $display("Testing clock enable [REQ_CLOCK_ENABLE]");
            
            // Test CKE high - operations work
            initialize_signals();
            Cke = 1;
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100000);
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'hABCD);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'hABCD) $fatal(1, "FAIL [REQ_CLOCK_ENABLE]: Operations not working with CKE high");
            
            // Test CKE low - operations paused
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h1234);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            Cke = 0;
            wait_time(30);
            // Data should not change while CKE is low
            if (Dq !== 16'h1234) $fatal(1, "FAIL [REQ_CLOCK_ENABLE]: Read data changed with CKE low");
            Cke = 1;
            
            // Test disabled during read
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_load_mode_reg(12'b000000100000);
            wait_time(2);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_write(2'b00, 9'h000, 0, 16'h5678);
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            Cke = 0;
            wait_time(30);
            if (Dq !== 16'hZ) $fatal(1, "FAIL [REQ_CLOCK_ENABLE]: Read not paused with CKE low");
            Cke = 1;
            
            // Test disabled during write
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            Cke = 0;
            issue_write(2'b00, 9'h000, 0, 16'h9ABC);
            wait_time(20);
            Cke = 1;
            wait_time(20);
            issue_read(2'b00, 9'h000, 0);
            wait_time(30);
            if (Dq !== 16'h9ABC) $fatal(1, "FAIL [REQ_CLOCK_ENABLE]: Write not paused with CKE low");
            
            $display("PASS [REQ_CLOCK_ENABLE]: All clock enable tests passed");
        end
    endtask
    
    // Test: Auto Refresh [REQ_AUTO_REFRESH]
    task test_auto_refresh;
        begin
            $display("Testing auto refresh [REQ_AUTO_REFRESH]");
            
            // Test refresh with all banks precharged
            initialize_signals();
            issue_precharge(2'b00, 1);
            wait_time(20);
            issue_auto_refresh;
            wait_time(20);
            // Should not cause errors
            
            // Test refresh with active bank
            issue_activate(2'b00, 12'h000);
            wait_time(20);
            issue_auto_refresh;
            wait_time(20);
            // Should not cause errors
            
            $display("PASS [REQ_AUTO_REFRESH]: All auto refresh tests passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        initialize_signals();
        
        // Run all tests
        test_command_decode;
        test_mode_register;
        test_bank_activate;
        test_precharge;
        test_read_operation;
        test_write_operation;
        test_auto_precharge_read;
        test_auto_precharge_write;
        test_burst_operation;
        test_burst_terminate;
        test_data_bus_control;
        test_clock_enable;
        test_auto_refresh;
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
