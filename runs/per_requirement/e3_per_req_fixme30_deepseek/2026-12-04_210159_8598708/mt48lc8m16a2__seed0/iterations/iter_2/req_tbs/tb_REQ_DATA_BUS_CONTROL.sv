`timescale 1ns/1ps

module tb_REQ_DATA_BUS_CONTROL;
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
    logic [15:0] dq_drive;
    logic        dq_drive_en;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DQ bus control
    assign Dq = dq_drive_en ? dq_drive : 16'hZ;
    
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
    task automatic issue_command(input logic cs, ras, cas, we);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to wait for timing parameter
    task automatic wait_time(input real time_ns);
        #(time_ns);
    endtask
    
    // Task to initialize SDRAM with proper timing
    task automatic init_sdram();
        Cke = 1;
        Dqm = 2'b00;
        dq_drive = 16'hZ;
        dq_drive_en = 0;
        
        // NOP commands
        repeat(3) issue_command(1, 1, 1, 1);
        
        // Precharge all banks
        Addr = 12'h400; // A10 high for all banks
        Ba = 2'b00;
        issue_command(0, 0, 1, 0);
        wait_time(20); // tRP
        
        // Auto refresh (2 cycles with tRC timing)
        repeat(2) begin
            issue_command(0, 0, 0, 1);
            issue_command(1, 1, 1, 1);
            wait_time(66); // tRC
        end
        
        // Load mode register: CAS=2, burst=1, sequential
        Addr = 12'b000000100000; // CL=2, BL=1
        Ba = 2'b00;
        issue_command(0, 0, 0, 0);
        issue_command(1, 1, 1, 1);
        wait_time(66); // tRC
    endtask
    
    // Task to activate row with proper timing
    task automatic activate_row(input [1:0] bank, input [11:0] row);
        Ba = bank;
        Addr = row;
        issue_command(0, 0, 1, 1);
        issue_command(1, 1, 1, 1);
        wait_time(20); // tRCD
    endtask
    
    // Task to perform read
    task automatic read_op(input [1:0] bank, input [11:0] col, input [1:0] dqm);
        Ba = bank;
        Addr = col;
        Dqm = dqm;
        issue_command(0, 1, 0, 1);
        issue_command(1, 1, 1, 1);
    endtask
    
    // Task to perform write
    task automatic write_op(input [1:0] bank, input [11:0] col, input [15:0] data, input [1:0] dqm);
        Ba = bank;
        Addr = col;
        Dqm = dqm;
        dq_drive = data;
        dq_drive_en = 1;
        issue_command(0, 1, 0, 0);
        issue_command(1, 1, 1, 1);
        dq_drive_en = 0;
        wait_time(15); // tWR
    endtask
    
    // Task to precharge bank with proper timing
    task automatic precharge_bank(input [1:0] bank);
        Ba = bank;
        Addr = 12'h400; // A10 high
        issue_command(0, 0, 1, 0);
        issue_command(1, 1, 1, 1);
        wait_time(20); // tRP
    endtask
    
    // Task to check DQ state after read with CAS latency
    task automatic check_dq_after_read(input [15:0] expected, input string check_name);
        // Wait for CAS latency (2 cycles) + access time
        repeat(2) @(posedge Clk);
        #7; // tAC = 6ns, sample after access time
        if (Dq !== expected) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s - Expected %h, got %h", check_name, expected, Dq);
        end
    endtask
    
    // Task to check high-impedance after burst
    task automatic check_highz_after_read(input string check_name);
        // Wait for burst to complete (1 cycle for BL=1) + tHZ
        repeat(3) @(posedge Clk);
        #7; // tHZ = 7ns
        if (Dq !== 16'hZ) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s - Expected high-Z, got %h", check_name, Dq);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 2'b00;
        dq_drive = 16'hZ;
        dq_drive_en = 0;
        
        // Wait for reset
        #20;
        
        // Initialize SDRAM
        init_sdram();
        
        // Test 1: read_output_enabled - Basic read with data output
        activate_row(2'b00, 12'h000);
        write_op(2'b00, 12'h000, 16'hA5A5, 2'b00);
        precharge_bank(2'b00);
        wait_time(44); // tRAS before next activate
        
        activate_row(2'b00, 12'h000);
        read_op(2'b00, 12'h000, 2'b00);
        check_dq_after_read(16'hA5A5, "read_output_enabled");
        check_highz_after_read("read_output_enabled - after burst");
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        // Test 2: output_disabled_driver_released - DQ should be high-Z after read
        activate_row(2'b00, 12'h000);
        read_op(2'b00, 12'h000, 2'b00);
        check_dq_after_read(16'hA5A5, "output_disabled_driver_released - data valid");
        check_highz_after_read("output_disabled_driver_released - after burst");
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        // Test 3: read_unmasked - Full 16-bit read
        activate_row(2'b00, 12'h001);
        write_op(2'b00, 12'h001, 16'h3C3C, 2'b00);
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        activate_row(2'b00, 12'h001);
        read_op(2'b00, 12'h001, 2'b00);
        check_dq_after_read(16'h3C3C, "read_unmasked");
        check_highz_after_read("read_unmasked - after burst");
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        // Test 4: read_low_byte_masked - DQM[0]=1 masks lower byte
        activate_row(2'b00, 12'h002);
        write_op(2'b00, 12'h002, 16'hF0F0, 2'b00);
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        activate_row(2'b00, 12'h002);
        read_op(2'b00, 12'h002, 2'b01); // Mask low byte
        check_dq_after_read(16'hF000, "read_low_byte_masked");
        check_highz_after_read("read_low_byte_masked - after burst");
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        // Test 5: read_high_byte_masked - DQM[1]=1 masks high byte
        activate_row(2'b00, 12'h003);
        write_op(2'b00, 12'h003, 16'h0FF0, 2'b00);
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        activate_row(2'b00, 12'h003);
        read_op(2'b00, 12'h003, 2'b10); // Mask high byte
        check_dq_after_read(16'h00F0, "read_high_byte_masked");
        check_highz_after_read("read_high_byte_masked - after burst");
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        // Test 6: read_both_bytes_masked - DQM[1:0]=11 masks both bytes
        activate_row(2'b00, 12'h004);
        write_op(2'b00, 12'h004, 16'hABCD, 2'b00);
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        activate_row(2'b00, 12'h004);
        read_op(2'b00, 12'h004, 2'b11); // Mask both bytes
        check_dq_after_read(16'h0000, "read_both_bytes_masked");
        check_highz_after_read("read_both_bytes_masked - after burst");
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        // Test write masking behavior
        // Write with low byte masked
        activate_row(2'b00, 12'h005);
        write_op(2'b00, 12'h005, 16'h1234, 2'b01); // Mask low byte
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        activate_row(2'b00, 12'h005);
        read_op(2'b00, 12'h005, 2'b00);
        check_dq_after_read(16'h1200, "write_low_byte_masked");
        check_highz_after_read("write_low_byte_masked - after burst");
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        // Write with high byte masked
        activate_row(2'b00, 12'h006);
        write_op(2'b00, 12'h006, 16'h5678, 2'b10); // Mask high byte
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        activate_row(2'b00, 12'h006);
        read_op(2'b00, 12'h006, 2'b00);
        check_dq_after_read(16'h0078, "write_high_byte_masked");
        check_highz_after_read("write_high_byte_masked - after burst");
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        // Write with both bytes masked
        activate_row(2'b00, 12'h007);
        write_op(2'b00, 12'h007, 16'h9ABC, 2'b11); // Mask both bytes
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        activate_row(2'b00, 12'h007);
        read_op(2'b00, 12'h007, 2'b00);
        check_dq_after_read(16'h0000, "write_both_bytes_masked");
        check_highz_after_read("write_both_bytes_masked - after burst");
        precharge_bank(2'b00);
        wait_time(44); // tRAS
        
        // Final precharge and cleanup
        precharge_bank(2'b00);
        #20;
        
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Testbench timeout");
    end

endmodule
