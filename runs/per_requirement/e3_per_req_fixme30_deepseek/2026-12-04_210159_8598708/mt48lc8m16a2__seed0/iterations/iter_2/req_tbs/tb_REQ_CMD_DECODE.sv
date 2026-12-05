`timescale 1ns/1ps

module tb_REQ_CMD_DECODE;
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
    
    // Test control
    initial begin
        // Initialize signals
        Addr = 12'h0;
        Ba = 2'b0;
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Dqm = 2'b0;
        
        // Wait for initialization
        @(posedge Clk);
        #1;
        
        // Test all command decodes
        test_activate_command();
        test_auto_refresh_command();
        test_burst_terminate_command();
        test_load_mode_register_command();
        test_precharge_command();
        test_read_command();
        test_write_command();
        test_nop_command();
        test_chip_deselected();
        
        $display("PASS: [REQ_CMD_DECODE]");
        $finish;
    end
    
    // Task to apply command and verify observable behavior
    task automatic apply_command(
        input logic cs_n_val,
        input logic ras_n_val,
        input logic cas_n_val,
        input logic we_n_val,
        input logic [11:0] addr_val,
        input logic [1:0] ba_val
    );
        @(negedge Clk);
        #1;
        Cs_n = cs_n_val;
        Ras_n = ras_n_val;
        Cas_n = cas_n_val;
        We_n = we_n_val;
        Addr = addr_val;
        Ba = ba_val;
        @(posedge Clk);
        #1;
        // Reset to NOP state
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
    endtask
    
    // Test activate command
    task automatic test_activate_command();
        logic [15:0] read_data;
        // Activate bank 0 row 0x123
        apply_command(1'b0, 1'b0, 1'b1, 1'b1, 12'h123, 2'b00);
        // Write data to activated row
        apply_command(1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b00);
        @(negedge Clk);
        Dq = 16'hA5A5;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        // Read back data
        apply_command(1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
        @(negedge Clk);
        #1;
        read_data = Dq;
        if (read_data !== 16'hA5A5)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not decoded correctly - data mismatch");
        // Precharge bank 0
        apply_command(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b00);
    endtask
    
    // Test auto-refresh command
    task automatic test_auto_refresh_command();
        logic [15:0] read_data;
        // Activate bank 1 row 0x456
        apply_command(1'b0, 1'b0, 1'b1, 1'b1, 12'h456, 2'b01);
        // Write data
        apply_command(1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b01);
        @(negedge Clk);
        Dq = 16'h3C3C;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        // Auto-refresh
        apply_command(1'b0, 1'b0, 1'b0, 1'b1, 12'h000, 2'b00);
        // Read back data after refresh
        apply_command(1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b01);
        @(negedge Clk);
        #1;
        read_data = Dq;
        if (read_data !== 16'h3C3C)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto-refresh command not decoded correctly - data lost");
        // Precharge bank 1
        apply_command(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b01);
    endtask
    
    // Test burst terminate command
    task automatic test_burst_terminate_command();
        // Burst terminate should not affect memory state
        apply_command(1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
        // Verify no unexpected state change by performing a NOP
        apply_command(1'b0, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
    endtask
    
    // Test load mode register command
    task automatic test_load_mode_register_command();
        logic [15:0] read_data;
        // Load mode register with CAS latency 2, burst length 1
        apply_command(1'b0, 1'b0, 1'b0, 1'b0, 12'h020, 2'b00);
        // Activate bank 2 row 0x789
        apply_command(1'b0, 1'b0, 1'b1, 1'b1, 12'h789, 2'b10);
        // Write data
        apply_command(1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b10);
        @(negedge Clk);
        Dq = 16'hF0F0;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        // Read back data
        apply_command(1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b10);
        @(negedge Clk);
        #1;
        read_data = Dq;
        if (read_data !== 16'hF0F0)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Load mode register command not decoded correctly - data mismatch");
        // Precharge bank 2
        apply_command(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b10);
    endtask
    
    // Test precharge command
    task automatic test_precharge_command();
        logic [15:0] read_data;
        // Activate bank 3 row 0xABC
        apply_command(1'b0, 1'b0, 1'b1, 1'b1, 12'hABC, 2'b11);
        // Write data
        apply_command(1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b11);
        @(negedge Clk);
        Dq = 16'h0FF0;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        // Precharge bank 3
        apply_command(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b11);
        // Activate different row in same bank
        apply_command(1'b0, 1'b0, 1'b1, 1'b1, 12'h111, 2'b11);
        // Read from new row - should not have old data
        apply_command(1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b11);
        @(negedge Clk);
        #1;
        read_data = Dq;
        if (read_data === 16'h0FF0)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge command not decoded correctly - old data still accessible");
        // Precharge bank 3
        apply_command(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b11);
    endtask
    
    // Test read command
    task automatic test_read_command();
        logic [15:0] read_data;
        // Activate bank 0 row 0x222
        apply_command(1'b0, 1'b0, 1'b1, 1'b1, 12'h222, 2'b00);
        // Write data
        apply_command(1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b00);
        @(negedge Clk);
        Dq = 16'h1234;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        // Read command
        apply_command(1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
        @(negedge Clk);
        #1;
        read_data = Dq;
        if (read_data !== 16'h1234)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Read command not decoded correctly - data mismatch");
        // Precharge bank 0
        apply_command(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b00);
    endtask
    
    // Test write command
    task automatic test_write_command();
        logic [15:0] read_data;
        // Activate bank 1 row 0x333
        apply_command(1'b0, 1'b0, 1'b1, 1'b1, 12'h333, 2'b01);
        // Write command
        apply_command(1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b01);
        @(negedge Clk);
        Dq = 16'h5678;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        // Read back to verify write
        apply_command(1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b01);
        @(negedge Clk);
        #1;
        read_data = Dq;
        if (read_data !== 16'h5678)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Write command not decoded correctly - data mismatch");
        // Precharge bank 1
        apply_command(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b01);
    endtask
    
    // Test NOP command
    task automatic test_nop_command();
        // NOP should not change any state
        apply_command(1'b0, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
        // Verify no data corruption by performing a simple operation
        apply_command(1'b0, 1'b0, 1'b1, 1'b1, 12'h444, 2'b00);
        apply_command(1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b00);
        @(negedge Clk);
        Dq = 16'hABCD;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        apply_command(1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
        @(negedge Clk);
        #1;
        if (Dq !== 16'hABCD)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] NOP command not decoded correctly - state corrupted");
        apply_command(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b00);
    endtask
    
    // Test chip deselected
    task automatic test_chip_deselected();
        // Chip deselected should not change any state
        apply_command(1'b1, 1'b0, 1'b0, 1'b0, 12'h000, 2'b00);
        apply_command(1'b1, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
        // Verify no state change by performing a simple operation
        apply_command(1'b0, 1'b0, 1'b1, 1'b1, 12'h555, 2'b00);
        apply_command(1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b00);
        @(negedge Clk);
        Dq = 16'hDEAD;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        apply_command(1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
        @(negedge Clk);
        #1;
        if (Dq !== 16'hDEAD)
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Chip deselected command not decoded correctly - state corrupted");
        apply_command(1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b00);
    endtask

endmodule
