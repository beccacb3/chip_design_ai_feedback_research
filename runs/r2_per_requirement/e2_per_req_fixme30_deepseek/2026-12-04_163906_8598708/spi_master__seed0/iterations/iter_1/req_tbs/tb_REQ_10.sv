module tb_REQ_10;
    // DUT interface signals
    logic clk;
    logic rst;
    wire [7:0] data;
    logic wr;
    logic rd;
    logic buffempty;
    logic [2:0] prescaller;
    logic sck;
    logic mosi;
    logic miso;
    logic ss;
    logic lsbfirst;
    logic [1:0] mode;
    logic senderr;
    logic res_senderr;
    logic charreceived;
    
    // Testbench control
    int test_count;
    
    // Data drive signals for tri-state control
    logic [7:0] data_drive;
    logic data_drive_en;
    
    // Tri-state data bus
    assign data = data_drive_en ? data_drive : 8'hZ;
    
    // DUT instantiation
    spi_master dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to reset DUT
    task reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_drive = 8'h00;
        data_drive_en = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        @(negedge clk);
        rst = 0;
        @(negedge clk);
    endtask
    
    // Task to write data to DUT
    task write_data(input [7:0] write_val);
        @(negedge clk);
        data_drive = write_val;
        data_drive_en = 1;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_drive_en = 0;
        data_drive = 8'h00;
    endtask
    
    // Task to read data from DUT
    task read_data(output [7:0] read_val);
        @(negedge clk);
        rd = 1;
        @(negedge clk);
        read_val = data;
        rd = 0;
    endtask
    
    // Task to wait for transmission completion
    task wait_for_transmission();
        int wait_count;
        wait_count = 0;
        while (buffempty == 0 && wait_count < 1000) begin
            @(negedge clk);
            wait_count++;
        end
        if (wait_count >= 1000) begin
            $fatal(1, "FAIL: [REQ_10] Transmission timeout");
        end
    endtask
    
    // Test 1: read_active - data port drives output buffer when rd is asserted
    task test_read_active();
        logic [7:0] read_val;
        logic [7:0] expected_data;
        
        // Reset DUT
        reset_dut();
        
        // Write data to DUT
        write_data(8'hA5);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Read data back
        read_data(read_val);
        
        // Expected data should be 8'hA5 (assuming no slave response)
        expected_data = 8'hA5;
        
        // Check if data matches expected
        if (read_val !== expected_data) begin
            $fatal(1, "FAIL: [REQ_10] Read active: data port mismatch. Expected %h, got %h", expected_data, read_val);
        end
        
        // Check that data port is driven (not high-impedance) when rd is asserted
        // We can verify this by checking that data is not all X's
        if (read_val === 8'hXX) begin
            $fatal(1, "FAIL: [REQ_10] Read active: data port is high-impedance when rd is asserted");
        end
        
        $display("PASS: [REQ_10] read_active test passed");
    endtask
    
    // Test 2: read_inactive - data port is high-impedance when rd is not asserted
    task test_read_inactive();
        logic [7:0] read_val;
        
        // Reset DUT
        reset_dut();
        
        // Write data to DUT
        write_data(8'h5A);
        
        // Wait for transmission to complete
        wait_for_transmission();
        
        // Check data port when rd is not asserted
        @(negedge clk);
        rd = 0;
        @(negedge clk);
        
        // Read data port value
        read_val = data;
        
        // Check if data port is high-impedance (all X's)
        if (read_val !== 8'hXX) begin
            $fatal(1, "FAIL: [REQ_10] Read inactive: data port is not high-impedance when rd is not asserted. Got %h", read_val);
        end
        
        $display("PASS: [REQ_10] read_inactive test passed");
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Run tests
        test_read_active();
        test_count++;
        
        test_read_inactive();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_10]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_10] Testbench timeout");
    end

endmodule
