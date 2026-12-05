module tb_REQ_DATA_ACK_STATE;
    // DUT interface
    logic scl = 1;
    logic sda;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench signals
    logic sda_drive;
    logic sda_read;
    
    // Drive sda with tri-state
    assign sda = sda_drive ? 1'b0 : 1'bz;
    assign sda_read = sda;
    
    // I2C timing parameters
    localparam HALF_PERIOD = 5;
    localparam BIT_DELAY = 1;
    
    // Test control
    int error_count = 0;
    
    // Task: Generate start condition
    task start_condition();
        begin
            sda_drive = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
            sda_drive = 0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Generate stop condition
    task stop_condition();
        begin
            scl = 0;
            #(HALF_PERIOD);
            sda_drive = 0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Send a byte (MSB first)
    task send_byte(input [7:0] data);
        begin
            for (int i = 7; i >= 0; i--) begin
                scl = 0;
                #(BIT_DELAY);
                sda_drive = data[i];
                #(HALF_PERIOD - BIT_DELAY);
                scl = 1;
                #(HALF_PERIOD);
            end
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Read a byte from slave (MSB first)
    task read_byte(output [7:0] data);
        begin
            data = 8'h00;
            for (int i = 7; i >= 0; i--) begin
                scl = 0;
                #(BIT_DELAY);
                sda_drive = 1; // Release SDA for slave to drive
                #(HALF_PERIOD - BIT_DELAY);
                scl = 1;
                #(HALF_PERIOD);
                data[i] = sda_read;
            end
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Send ACK
    task send_ack();
        begin
            scl = 0;
            #(BIT_DELAY);
            sda_drive = 0;
            #(HALF_PERIOD - BIT_DELAY);
            scl = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Send NACK
    task send_nack();
        begin
            scl = 0;
            #(BIT_DELAY);
            sda_drive = 1;
            #(HALF_PERIOD - BIT_DELAY);
            scl = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Check SDA level
    task check_sda(input logic expected, input string msg);
        begin
            #(BIT_DELAY);
            if (sda_read !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] %s - Expected SDA=%0b, got %0b", msg, expected, sda_read);
            end
        end
    endtask
    
    // Task: Initialize I2C bus
    task init_bus();
        begin
            sda_drive = 1;
            scl = 1;
            #(HALF_PERIOD * 2);
        end
    endtask
    
    // Test 1: Read continue - slave sends data, master ACKs, slave continues
    task test_read_continue();
        logic [7:0] read_data;
        begin
            $display("Starting read_continue test");
            init_bus();
            
            // Start condition
            start_condition();
            
            // Send address with read bit (0x20 | 0x01 = 0x21)
            send_byte(8'h21);
            #(BIT_DELAY);
            check_sda(0, "Address ACK expected");
            #(HALF_PERIOD);
            
            // Send memory address
            send_byte(8'h00);
            #(BIT_DELAY);
            check_sda(0, "Memory address ACK expected");
            #(HALF_PERIOD);
            
            // Read data byte
            read_byte(read_data);
            #(BIT_DELAY);
            
            // Send ACK to continue
            send_ack();
            #(HALF_PERIOD * 2);
            
            // Read next data byte (should continue)
            read_byte(read_data);
            #(BIT_DELAY);
            check_sda(0, "Data ACK expected after continue");
            #(HALF_PERIOD);
            
            // Send NACK to stop
            send_nack();
            #(HALF_PERIOD * 2);
            
            // Stop condition
            stop_condition();
            #(HALF_PERIOD * 2);
            
            $display("read_continue test completed");
        end
    endtask
    
    // Test 2: Read stop - slave sends data, master NACKs, slave stops
    task test_read_stop();
        logic [7:0] read_data;
        begin
            $display("Starting read_stop test");
            init_bus();
            
            // Start condition
            start_condition();
            
            // Send address with read bit
            send_byte(8'h21);
            #(BIT_DELAY);
            check_sda(0, "Address ACK expected");
            #(HALF_PERIOD);
            
            // Send memory address
            send_byte(8'h01);
            #(BIT_DELAY);
            check_sda(0, "Memory address ACK expected");
            #(HALF_PERIOD);
            
            // Read data byte
            read_byte(read_data);
            #(BIT_DELAY);
            
            // Send NACK to stop
            send_nack();
            #(HALF_PERIOD * 2);
            
            // Try to read another byte - slave should not respond
            read_byte(read_data);
            #(BIT_DELAY);
            check_sda(1, "SDA should be high after NACK (slave stopped)");
            #(HALF_PERIOD);
            
            // Stop condition
            stop_condition();
            #(HALF_PERIOD * 2);
            
            $display("read_stop test completed");
        end
    endtask
    
    // Test 3: Write continue - master sends data, slave ACKs, continues
    task test_write_continue();
        begin
            $display("Starting write_continue test");
            init_bus();
            
            // Start condition
            start_condition();
            
            // Send address with write bit (0x20 | 0x00 = 0x20)
            send_byte(8'h20);
            #(BIT_DELAY);
            check_sda(0, "Address ACK expected");
            #(HALF_PERIOD);
            
            // Send memory address
            send_byte(8'h02);
            #(BIT_DELAY);
            check_sda(0, "Memory address ACK expected");
            #(HALF_PERIOD);
            
            // Send first data byte
            send_byte(8'hAA);
            #(BIT_DELAY);
            check_sda(0, "Data ACK expected");
            #(HALF_PERIOD);
            
            // Send second data byte (should continue)
            send_byte(8'h55);
            #(BIT_DELAY);
            check_sda(0, "Second data ACK expected");
            #(HALF_PERIOD);
            
            // Stop condition
            stop_condition();
            #(HALF_PERIOD * 2);
            
            $display("write_continue test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1;
        #(HALF_PERIOD * 2);
        
        // Run tests
        test_read_continue();
        test_read_stop();
        test_write_continue();
        
        // All tests passed
        $display("PASS: [REQ_DATA_ACK_STATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Test timeout");
    end

endmodule
